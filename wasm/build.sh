#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/wasm"
EMSDK_DIR="${EMSDK_DIR:-${ROOT_DIR}/.emsdk}"
EMSDK_VERSION="${EMSDK_VERSION:-latest}"
JS_OUT="${OUT_DIR}/libebml_ng.js"
WASM_OUT="${OUT_DIR}/libebml_ng.wasm"
SKIP_BUILD=0

JS_OUT="${OUT_DIR}/libebml_ng.js"
WASM_OUT="${OUT_DIR}/libebml_ng.wasm"

# 🔥 Require emcc (installed by CI)
if ! command -v emcc >/dev/null 2>&1; then
  echo "error: emcc not found. Install Emscripten before running build." >&2
  exit 1
fi

echo "Using emcc: $(which emcc)"

# ✅ Collect sources safely
CPP_SOURCES=$(find "${ROOT_DIR}/src/libebml_ng" -type f -name '*.cpp')

if [[ -z "${CPP_SOURCES}" ]]; then
  echo "error: No C++ source files found." >&2
  exit 1
fi

mkdir -p "${OUT_DIR}"

# 🚀 Build WASM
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

echo "✅ Built:"
echo "  ${JS_OUT}"
echo "  ${WASM_OUT}"
