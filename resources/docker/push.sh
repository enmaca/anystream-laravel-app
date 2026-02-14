#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
cd "${ROOT_DIR}"

# Ensure docker is installed
DOCKER_BIN="$(command -v docker)"
if [ -z "${DOCKER_BIN}" ]; then
    echo "Error: Docker is not installed. Please install Docker and try again."
    exit 1
fi

# Prompt for GitHub Username if not set
if [ -z "${GITHUB_USERNAME:-}" ]; then
    read -p "Enter your GitHub Username: " GITHUB_USERNAME
    if [ -z "$GITHUB_USERNAME" ]; then
        echo "Error: No username provided. Exiting."
        exit 1
    fi
fi

# Define image name and GitHub Container Registry (GHCR) format
VERSION=$(cat VERSION)
LOCAL_IMAGE_NAME=$(cat resources/docker/IMAGE-NAME)
GHCR_NAMESPACE="${GHCR_NAMESPACE:-$GITHUB_USERNAME}"
GHCR_REPOSITORY="${GHCR_REPOSITORY:-docker-images}"
GHCR_IMAGE_PREFIX="ghcr.io/${GHCR_NAMESPACE}/${GHCR_REPOSITORY}/${LOCAL_IMAGE_NAME}"
ARCHITECTURES=(amd64)

# Check if already logged in to GHCR
if "${DOCKER_BIN}" info 2>/dev/null | grep -q "ghcr.io"; then
    echo "✅ Already logged in to GHCR. Skipping login."
    SKIP_LOGIN=true
else
    SKIP_LOGIN=false
fi

# Prompt for GitHub Personal Access Token if login is required
if [ "$SKIP_LOGIN" = "false" ]; then
    if [ -z "${GITHUB_PERSONAL_ACCESS_TOKEN:-}" ]; then
        read -s -p "Enter your GitHub Personal Access Token: " GITHUB_PERSONAL_ACCESS_TOKEN
        echo
        if [ -z "$GITHUB_PERSONAL_ACCESS_TOKEN" ]; then
            echo "Error: No token provided. Exiting."
            exit 1
        fi
    fi

    # Login to GHCR
    echo "Logging in to GitHub Container Registry (GHCR)..."
    echo "$GITHUB_PERSONAL_ACCESS_TOKEN" | "${DOCKER_BIN}" login ghcr.io -u "$GITHUB_USERNAME" --password-stdin
    if [ $? -ne 0 ]; then
        echo "Error: Docker login failed. Please check your credentials."
        exit 1
    fi
    echo "Login successful!"
fi

for arch in "${ARCHITECTURES[@]}"; do
    local_version_tag="${LOCAL_IMAGE_NAME}:${VERSION}-${arch}"
    local_latest_tag="${LOCAL_IMAGE_NAME}:latest-${arch}"

    if ! "${DOCKER_BIN}" image inspect "$local_version_tag" >/dev/null 2>&1; then
        echo "Error: Local image $local_version_tag not found. Please run build.sh first." >&2
        exit 1
    fi

    remote_version_tag="${GHCR_IMAGE_PREFIX}:${VERSION}-${arch}"
    remote_latest_tag="${GHCR_IMAGE_PREFIX}:latest-${arch}"

    echo "Tagging $local_version_tag as $remote_version_tag"
    "${DOCKER_BIN}" tag "$local_version_tag" "$remote_version_tag"

    echo "Tagging $local_latest_tag as $remote_latest_tag"
    "${DOCKER_BIN}" tag "$local_latest_tag" "$remote_latest_tag"

    echo "Pushing $remote_version_tag"
    "${DOCKER_BIN}" push "$remote_version_tag"

    echo "Pushing $remote_latest_tag"
    "${DOCKER_BIN}" push "$remote_latest_tag"
done

for tag in "$VERSION" "latest"; do
    remote_manifest="${GHCR_IMAGE_PREFIX}:${tag}"
    manifest_refs=()
    for arch in "${ARCHITECTURES[@]}"; do
        manifest_refs+=("${GHCR_IMAGE_PREFIX}:${tag}-${arch}")
    done

    if [ "${#manifest_refs[@]}" -eq 0 ]; then
        echo "Skipping manifest creation for ${remote_manifest}; no architectures were pushed."
        continue
    fi

    "${DOCKER_BIN}" manifest rm "$remote_manifest" >/dev/null 2>&1 || true
    "${DOCKER_BIN}" manifest create "$remote_manifest" "${manifest_refs[@]}"
    "${DOCKER_BIN}" manifest push "$remote_manifest"
done

echo "✅ Docker images successfully published to GHCR under ${GHCR_IMAGE_PREFIX}:${VERSION} and :latest"
