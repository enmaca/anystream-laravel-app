#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
ENV_FILE="${ROOT_DIR}/.env"
EXAMPLE_ENV="${ROOT_DIR}/.env.example"

cd "${ROOT_DIR}"

if [[ -f "${EXAMPLE_ENV}" && ! -f "${ENV_FILE}" ]]; then
  cp "${EXAMPLE_ENV}" "${ENV_FILE}"
fi

export COMPOSER_HOME="/app/.composer"
mkdir -p "${COMPOSER_HOME}" || true
chmod 777 "${COMPOSER_HOME}" || true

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
  if [[ -t 0 ]]; then
    read -rs -p "Enter GITHUB_TOKEN (leave empty to skip): " GITHUB_TOKEN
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
  else
    echo "GITHUB_TOKEN not available; skipping composer auth." >&2
  fi
fi

if [[ -n "${GITHUB_TOKEN}" ]]; then
  composer config --global --auth github-oauth.github.com "${GITHUB_TOKEN}" || true
fi

if [[ -f "${ENV_FILE}" ]]; then
  if ! grep -qE '^APP_KEY=.+' "${ENV_FILE}"; then
    php artisan key:generate --force
  fi
fi

COMPOSER_FLAGS="${COMPOSER_FLAGS:-}"
composer update ${COMPOSER_FLAGS}

export NPM_CONFIG_CACHE="/app/.npm-cache"
mkdir -p "${NPM_CONFIG_CACHE}" || true
chmod 777 "${NPM_CONFIG_CACHE}" || true

if [[ -d "${ROOT_DIR}/vendor/uxmaltech/backoffice-ui" ]]; then
  HUSKY=0 npm install --prefix "${ROOT_DIR}/vendor/uxmaltech/backoffice-ui"
fi

HUSKY=0 npm install

if [[ "${RUN_MIGRATIONS:-0}" == "1" ]]; then
  php artisan migrate --force
fi
