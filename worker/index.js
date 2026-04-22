import createEbmlModule from "../build/wasm/libebml_ng.js";
import wasmBinary from "../build/wasm/libebml_ng.wasm";

const wasmModulePromise = createEbmlModule({
  wasmBinary,
});

export default {
  async fetch(request) {
    if (request.method !== "POST") {
      return new Response(
        JSON.stringify({
          error: "Use POST with EBML binary payload in the request body.",
        }),
        {
          status: 405,
          headers: { "content-type": "application/json" },
        },
      );
    }

    const module = await wasmModulePromise;
    module._ebml_parser_init();

    const bytes = new Uint8Array(await request.arrayBuffer());
    if (bytes.length === 0) {
      return new Response(
        JSON.stringify({ error: "Empty request body." }),
        { status: 400, headers: { "content-type": "application/json" } },
      );
    }

    const ptr = module._malloc(bytes.length);
    module.HEAPU8.set(bytes, ptr);

    const resultPtr = module._parse_ebml(ptr, bytes.length);
    const jsonText = module.UTF8ToString(resultPtr);

    module._free(ptr);

    return new Response(jsonText, {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  },
};
