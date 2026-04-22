#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/wasm"

if ! command -v emcc >/dev/null 2>&1; then
  echo "error: emcc not found. Activate Emscripten first (e.g. source /path/to/emsdk_env.sh)." >&2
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
