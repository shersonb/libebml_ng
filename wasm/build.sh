#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/wasm"
EMSDK_DIR="${EMSDK_DIR:-${ROOT_DIR}/.emsdk}"
EMSDK_VERSION="${EMSDK_VERSION:-latest}"
JS_OUT="${OUT_DIR}/libebml_ng.js"
WASM_OUT="${OUT_DIR}/libebml_ng.wasm"
SKIP_BUILD=0

ensure_emcc() {
  if command -v emcc >/dev/null 2>&1; then
    return 0
  fi

  if [[ -f "${JS_OUT}" && -f "${WASM_OUT}" ]]; then
    echo "warning: emcc not found; using existing wasm artifacts." >&2
    echo "  ${JS_OUT}" >&2
    echo "  ${WASM_OUT}" >&2
    SKIP_BUILD=1
    return 0
  fi

  if ! command -v git >/dev/null 2>&1; then
    echo "error: emcc not found and git is unavailable to bootstrap Emscripten." >&2
    exit 1
  fi

  if ! command -v python3 >/dev/null 2>&1; then
    echo "error: emcc not found and python3 is unavailable to bootstrap Emscripten." >&2
    exit 1
  fi

  if [[ ! -d "${EMSDK_DIR}" ]]; then
    echo "emcc not found; installing emsdk into ${EMSDK_DIR} ..."
    git clone --depth 1 https://github.com/emscripten-core/emsdk.git "${EMSDK_DIR}"
  fi

  (
    cd "${EMSDK_DIR}"
    ./emsdk install "${EMSDK_VERSION}"
    ./emsdk activate "${EMSDK_VERSION}"
  )

  # shellcheck disable=SC1090
  source "${EMSDK_DIR}/emsdk_env.sh"

  if ! command -v emcc >/dev/null 2>&1; then
    echo "error: emsdk bootstrap completed, but emcc is still unavailable." >&2
    exit 1
  fi
}

ensure_emcc

if [[ "${SKIP_BUILD}" -eq 1 ]]; then
  exit 0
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
  -o "${JS_OUT}"

echo "Built:"
echo "  ${JS_OUT}"
echo "  ${WASM_OUT}"
