#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

# ────────────────────── Config ──────────────────────
VERSION_FILE="${ROOT_DIR}/VERSION"             # path to the file that stores semver
IMAGE_NAME="$(cat "${SCRIPT_DIR}/IMAGE-NAME")" # change if your repo uses another base name
DOCKER_BIN="$(command -v docker)"              # autodetect docker binary
DOCKERFILE="${ROOT_DIR}/Dockerfile"
BUILD_CONTEXT="${ROOT_DIR}"
ENV_FILE="${ROOT_DIR}/.env"

cd "${ROOT_DIR}"

if [[ -z "${DOCKER_BIN}" ]]; then
  echo "Error: Docker is not installed. Please install Docker and try again." >&2
  exit 1
fi

GITHUB_TOKEN="${GITHUB_TOKEN:-}"
if [[ -z "${GITHUB_TOKEN}" && -f "${ENV_FILE}" ]]; then
  token_line="$(grep -E '^GITHUB_TOKEN=' "${ENV_FILE}" | tail -n 1 || true)"
  if [[ -n "${token_line}" ]]; then
    GITHUB_TOKEN="${token_line#GITHUB_TOKEN=}"
  fi
fi
if [[ -z "${GITHUB_TOKEN}" && -n "${GH_TOKEN:-}" ]]; then
  GITHUB_TOKEN="${GH_TOKEN}"
fi
if [[ -z "${GITHUB_TOKEN}" && -n "$(command -v gh 2>/dev/null)" ]]; then
  GITHUB_TOKEN="$(gh auth token 2>/dev/null || true)"
fi
if [[ -z "${GITHUB_TOKEN}" && -n "$(command -v git 2>/dev/null)" ]]; then
  git_creds="$(printf "protocol=https\nhost=github.com\n\n" | git credential fill 2>/dev/null || true)"
  if [[ -n "${git_creds}" ]]; then
    GITHUB_TOKEN="$(printf "%s\n" "${git_creds}" | awk -F= '/^password=/{print substr($0,10); exit}')"
  fi
fi

persist_env_token() {
  local env_file="$1"
  local token="$2"
  if [[ -z "${env_file}" || -z "${token}" ]]; then
    return 1
  fi
  if [[ ! -e "${env_file}" ]]; then
    touch "${env_file}" || return 1
  fi
  if [[ ! -w "${env_file}" ]]; then
    return 1
  fi
  if grep -qE '^GITHUB_TOKEN=' "${env_file}"; then
    perl -pi -e "s/^GITHUB_TOKEN=.*/GITHUB_TOKEN=${token}/" "${env_file}"
  else
    echo "GITHUB_TOKEN=${token}" >> "${env_file}"
  fi
}

persist_github_credentials() {
  local token="$1"
  if [[ -z "${token}" ]]; then
    return 1
  fi
  if ! command -v git >/dev/null 2>&1; then
    return 1
  fi
  printf "protocol=https\nhost=github.com\nusername=x-access-token\npassword=%s\n\n" "${token}" | git credential approve >/dev/null 2>&1 || true
}

if [[ -z "${GITHUB_TOKEN}" ]]; then
  read -rs -p "Enter GITHUB_TOKEN: " GITHUB_TOKEN
  echo
  if [[ -n "${GITHUB_TOKEN}" ]]; then
    store_pref="${GITHUB_TOKEN_STORE:-env}"
    stored=false
    if [[ "${store_pref}" == "env" || "${store_pref}" == "both" ]]; then
      if persist_env_token "${ENV_FILE}" "${GITHUB_TOKEN}"; then
        stored=true
      fi
    fi
    if [[ "${store_pref}" == "github" || "${store_pref}" == "both" || "${stored}" == "false" ]]; then
      persist_github_credentials "${GITHUB_TOKEN}" || true
    fi
  fi
fi

if [[ -z "${GITHUB_TOKEN}" ]]; then
  echo "Error: GITHUB_TOKEN is required to build the Docker image." >&2
  exit 1
fi

tmp_secret="$(mktemp -t github_token.XXXXXX)"
printf '%s' "${GITHUB_TOKEN}" > "${tmp_secret}"
chmod 600 "${tmp_secret}"
cleanup_secret() {
  rm -f "${tmp_secret}"
}
trap cleanup_secret EXIT

# ──────────────── CLI argument (optional) ────────────────
# Usage: ./build.sh [--release-minor | --release-major]
bump_level="patch"
if [[ $# -gt 0 ]]; then
  case "$1" in
    --release-minor) bump_level="minor" ;;
    --release-major) bump_level="major" ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
fi

# ────────────────── Read & bump version ─────────────
if [[ ! -f "${VERSION_FILE}" ]]; then
  echo "0.0.0" > "${VERSION_FILE}"
fi

current_version="$(cat "${VERSION_FILE}")"

IFS='.' read -r major minor patch <<< "${current_version}"

case "${bump_level}" in
  major)
    major=$((major + 1))
    minor=0
    patch=0
    ;;
  minor)
    minor=$((minor + 1))
    patch=0
    ;;
  patch)
    patch=$((patch + 1))
    ;;
esac

next_version="${major}.${minor}.${patch}"

echo "Current version : ${current_version}"
echo "Next version    : ${next_version}"

# update file
echo "${next_version}" > "${VERSION_FILE}"

# ─────────────────── Build image ────────────────────
export DOCKER_BUILDKIT=1
if ! "${DOCKER_BIN}" buildx version >/dev/null 2>&1; then
  echo "Error: docker buildx is required to build multi-architecture images." >&2
  echo "Install buildx or upgrade Docker before running this script." >&2
  exit 1
fi

platforms=("linux/amd64")

for platform in "${platforms[@]}"; do
  arch="${platform#linux/}"
  echo "Building ${IMAGE_NAME}:${next_version}-${arch} for ${platform}"
  tmp_tar="$(mktemp -t "${IMAGE_NAME//\//_}-${arch}.XXXXXX.tar")"
  "${DOCKER_BIN}" buildx build --platform "${platform}" \
    --secret "id=github_token,src=${tmp_secret}" \
    --file "${DOCKERFILE}" \
    --output "type=docker,name=${IMAGE_NAME}:${next_version}-${arch},dest=${tmp_tar}" \
    "${BUILD_CONTEXT}"
  "${DOCKER_BIN}" load -i "${tmp_tar}"
  rm -f "${tmp_tar}"
  "${DOCKER_BIN}" tag "${IMAGE_NAME}:${next_version}-${arch}" "${IMAGE_NAME}:latest-${arch}"
done

echo "Images built and tagged as:"
echo "  • ${IMAGE_NAME}:${next_version}-amd64"
echo "  • ${IMAGE_NAME}:latest-amd64"
echo "Run './build.sh --release-minor' or '--release-major' to bump different levels."
