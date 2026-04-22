#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/wasm"
EMSDK_DIR="${EMSDK_DIR:-${ROOT_DIR}/.cache/emsdk}"
EMSDK_VERSION="${EMSDK_VERSION:-latest}"
EMSDK_AUTO_INSTALL="${EMSDK_AUTO_INSTALL:-1}"

install_emscripten() {
  mkdir -p "$(dirname "${EMSDK_DIR}")"

  if [ ! -d "${EMSDK_DIR}" ]; then
    echo "emcc not found. Bootstrapping emsdk into ${EMSDK_DIR}..."
    git clone --depth 1 https://github.com/emscripten-core/emsdk.git "${EMSDK_DIR}"
  fi

  (
    cd "${EMSDK_DIR}"
    ./emsdk install "${EMSDK_VERSION}"
    ./emsdk activate "${EMSDK_VERSION}"
  )
}

load_emscripten_env() {
  # shellcheck source=/dev/null
  source "${EMSDK_DIR}/emsdk_env.sh" >/dev/null 2>&1
}

if ! command -v emcc >/dev/null 2>&1; then
  if [ "${EMSDK_AUTO_INSTALL}" != "1" ]; then
    echo "error: emcc not found and EMSDK_AUTO_INSTALL=0. Install emsdk or enable auto-install." >&2
    exit 1
  fi

  install_emscripten
  load_emscripten_env
fi

if ! command -v emcc >/dev/null 2>&1; then
  echo "error: emcc is still unavailable after emsdk bootstrap." >&2
  exit 1
fi

CPP_SOURCES=$(find "${ROOT_DIR}/src/libebml_ng" -type f -name '*.cpp' | tr '\n' ' ')

emcc \
  ${CPP_SOURCES} \
  "${ROOT_DIR}/wasm/bindings.cpp" \
  -I"${ROOT_DIR}/src" \
  -std=c++20 \
  -O3 \
  -s WASM=1 \
  -s MODULARIZE=1 \
  -s EXPORT_ES6=1 \
  -s ENVIRONMENT=worker \
  -s ALLOW_MEMORY_GROWTH=1 \
  -s EXPORTED_FUNCTIONS="['_malloc','_free','_ebml_parser_init','_parse_ebml']" \
  -s EXPORTED_RUNTIME_METHODS="['UTF8ToString']" \
  -o "${OUT_DIR}/libebml_ng.js"

echo "Built:"
echo "  ${OUT_DIR}/libebml_ng.js"
echo "  ${OUT_DIR}/libebml_ng.wasm"
