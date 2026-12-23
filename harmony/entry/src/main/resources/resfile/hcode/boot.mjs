import path from "node:path"
import { fileURLToPath, pathToFileURL } from "node:url"

if (process.platform === "openharmony") {
  Object.defineProperty(process, "platform", { value: "linux", configurable: true })
}

// --jitless removes WebAssembly. Photon still instantiates wasm at import time.
if (typeof WebAssembly === "undefined") {
  const memory = { buffer: new ArrayBuffer(65536) }
  const dummy = new Proxy(function wasmStub() {
    return 0
  }, {
    get(_target, prop) {
      if (prop === "exports") return dummy
      if (prop === "memory") return memory
      if (prop === "buffer") return memory.buffer
      return dummy
    },
    apply() {
      return 0
    },
    construct() {
      return dummy
    },
  })
  globalThis.WebAssembly = {
    Module: dummy,
    Instance: dummy,
    Memory: dummy,
    Table: dummy,
    instantiate: async () => ({ instance: dummy, module: dummy }),
    compile: async () => dummy,
    validate: () => false,
  }
}

const root = path.dirname(fileURLToPath(import.meta.url))
process.argv[1] = path.join(root, "opencode.mjs")
await import(pathToFileURL(process.argv[1]).href)
