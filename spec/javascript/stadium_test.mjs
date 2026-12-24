// Run with: node --test spec/javascript/stadium_test.mjs
import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { registerHooks } from "node:module"
import test from "node:test"
import { pathToFileURL } from "node:url"

const framework = execFileSync("bundle", ["info", "signal_chain_link", "--path"], { encoding: "utf8" }).trim()

// The browser finds these modules through the import map.
registerHooks({
  resolve(specifier, context, next) {
    const url = specifier.startsWith("signal_chain_link/") ? pathToFileURL(`${framework}/app/assets/javascripts/${specifier}.js`) :
      specifier.startsWith("stadium/") && new URL(`../../app/javascript/${specifier}.js`, import.meta.url)
    return url ? { url: url.href, format: "module", shortCircuit: true } : next(specifier, context)
  }
})

// Block lettering is traced from a canvas. Solid ink stands in for real glyphs.
globalThis.document = {
  createElement: () => ({
    getContext: () => ({
      measureText: string => ({ width: string.length * 50, actualBoundingBoxAscent: 90, actualBoundingBoxDescent: 0 }),
      fillText() {},
      getImageData: (x, y, width, height) => ({ data: new Uint8Array(width * height * 4).fill(255) })
    })
  })
}

const { Structure } = await import("signal_chain_link/structure")
const { distance } = await import("signal_chain_link/math")
const { ring } = await import("stadium/layout")
const { stadium } = await import("stadium/stadium")
const { skins } = await import("stadium/skins")

test("the stands close into a ring with no jumps", () => {
  for (const out of [0, 20, 40]) {
    for (let i = 0; i < 400; i++) assert.ok(distance(ring(i / 400, out), ring((i + 1) / 400, out)) < 4)
  }
})

test("every exit and link lights a zone that some part builds, and every exit leads to a place", () => {
  const built = new Structure({ materials: skins.ascii.names, aspect: 0.6,
    viewpoints: Object.values(stadium.places).map(({ stand }) => stand) })
  for (const { name, options, build } of stadium.parts) built.part(name, options, build)

  for (const [place, { exits, links }] of Object.entries(stadium.places)) {
    for (const destination of Object.keys(exits)) assert.ok(stadium.places[destination], `${place} leads to unknown ${destination}`)
    for (const zone of [...Object.values(exits), ...Object.values(links)]) assert.ok(built.zones.has(zone), `${place} needs the zone ${zone}`)
  }
})

test("every skin covers every material", () => {
  for (const [name, skin] of Object.entries(skins)) {
    assert.deepEqual(skins.ascii.names.filter(material => !skin.names.includes(material)), [], name)
  }
})
