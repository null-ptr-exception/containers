#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

KIBANA_VERSION="${KIBANA_VERSION:-7.17.29}"
NODE_VERSION="${NODE_VERSION:-20.19.2}"
BROTLI_VERSION="${BROTLI_VERSION:-1.1.1}"
IMAGE_TAG="${IMAGE_TAG:-kibana:${KIBANA_VERSION}-brotli-${BROTLI_VERSION}}"
BUILD_JOBS="${BUILD_JOBS:-}"
UBUNTU_MIRROR="${UBUNTU_MIRROR:-http://free.nchc.org.tw/ubuntu}"

echo "=== Building patched Kibana image ==="
echo "  IMAGE_TAG:      ${IMAGE_TAG}"
echo "  KIBANA_VERSION: ${KIBANA_VERSION}"
echo "  NODE_VERSION:   ${NODE_VERSION}"
echo "  BROTLI_VERSION: ${BROTLI_VERSION}"
echo "  BUILD_JOBS:     ${BUILD_JOBS:-auto}"
echo "  UBUNTU_MIRROR:  ${UBUNTU_MIRROR}"
echo "  CONTEXT:        ${SCRIPT_DIR}"

BUILD_ARGS=(
    --build-arg "KIBANA_VERSION=${KIBANA_VERSION}"
    --build-arg "NODE_VERSION=${NODE_VERSION}"
    --build-arg "BROTLI_VERSION=${BROTLI_VERSION}"
    --build-arg "UBUNTU_MIRROR=${UBUNTU_MIRROR}"
)

if [ -n "${BUILD_JOBS}" ]; then
    BUILD_ARGS+=(--build-arg "BUILD_JOBS=${BUILD_JOBS}")
fi

docker build \
    "${BUILD_ARGS[@]}" \
    -t "${IMAGE_TAG}" \
    "${SCRIPT_DIR}"

echo "=== Successfully built ${IMAGE_TAG} ==="
