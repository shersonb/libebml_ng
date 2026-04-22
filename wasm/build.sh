#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${OUT_DIR:-${ROOT_DIR}/build/wasm}"
JS_OUT="${OUT_DIR}/libebml_ng.js"
WASM_OUT="${OUT_DIR}/libebml_ng.wasm"

if [[ "${SKIP_WASM_BUILD:-0}" == "1" ]]; then
  echo "Skipping wasm build because SKIP_WASM_BUILD=1"
  exit 0
fi

if ! command -v emcc >/dev/null 2>&1; then
  echo "error: emcc not found. Install/activate Emscripten before running wasm/build.sh." >&2
  exit 1
fi

mkdir -p "${OUT_DIR}"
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
