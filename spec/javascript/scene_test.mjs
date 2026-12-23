// Run with: node --test spec/javascript/scene_test.mjs
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
import test from "node:test"

// The browser finds these modules through the import map.
registerHooks({
  resolve(specifier, context, next) {
    if (!/^(scene|stadium)\//.test(specifier)) return next(specifier, context)
    return { url: new URL(`../../app/javascript/${specifier}.js`, import.meta.url).href, format: "module", shortCircuit: true }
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

const { Camera } = await import("scene/camera")
const { Structure } = await import("scene/structure")
const { distance, turnBetween } = await import("scene/math")
const { ring } = await import("stadium/layout")
const { stadium } = await import("stadium/stadium")
const { skins } = await import("stadium/skins")

const structure = () => new Structure({ materials: ["brick", "tile"], aspect: 1, viewpoints: [[0, 1, 0]] })

function nodes({ nodeData, nodeCount }) {
  const floats = new Float32Array(nodeData)
  return Array.from({ length: nodeCount }, (_, i) => ({ at: [...floats.slice(i * 8, i * 8 + 3)], size: floats[i * 8 + 3] }))
}

test("a hole leaves neither marks nor solid behind", () => {
  const wall = structure().part("wall", {}, build =>
    build.surface("brick", { from: [-4, 0, -5], across: [8, 0, 0], up: [0, 4, 0], holes: [[3, 0, 2, 3]] }))
  const inside = ([x, y]) => Math.abs(x) < 1 && y < 3

  assert.ok(wall.nodeCount > 100)
  assert.equal(nodes(wall).filter(({ at }) => inside(at)).length, 0)
  const corners = new Float32Array(wall.hullData)
  let area = 0
  for (let i = 0; i < wall.hullCount; i += 3) {
    const [a, b, c] = [0, 1, 2].map(n => [corners[(i + n) * 4], corners[(i + n) * 4 + 1]])
    area += Math.abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) / 2
  }
  assert.ok(Math.abs(area - (8 * 4 - 2 * 3)) < 0.01, `solid area was ${area}`)
})

test("a null material leaves neither marks nor solid behind", () => {
  const panel = pick => structure().part("wall", {}, build =>
    build.surface(pick, { from: [-3, 0, -5], across: [6, 0, 0], up: [0, 3, 0] }))
  const whole = panel("brick"), half = panel(x => x < 3 ? "brick" : null)

  assert.ok(nodes(half).every(({ at }) => at[0] < 0))
  assert.equal(half.hullCount, whole.hullCount / 2)
})

test("surfaces only get small marks near a viewpoint", () => {
  const smallest = z => Math.min(...nodes(structure().part("wall", {}, build =>
    build.surface("brick", { from: [-2, 0, z], across: [4, 0, 0], up: [0, 4, 0] }))).map(({ size }) => size))

  assert.equal(smallest(-3), 1 / 16)
  assert.ok(smallest(-60) >= 0.5)
})

test("a zone spans everything built inside it, in world space", () => {
  const build = structure()
  build.part("room", { at: [10, 0, 0], turn: 90 }, room =>
    room.zone("door", () => room.box("brick", { from: [-1, 0, -4], size: [2, 3, 1] })))
  const { low, high } = build.zones.get("door")

  assert.deepEqual(low.map(Math.round), [13, 0, -1])
  assert.deepEqual(high.map(Math.round), [14, 3, 1])
})

test("an unknown material is reported by name", () => {
  assert.throws(() => structure().part("wall", {}, build => build.node("marble", [0, 0, 0])), /marble/)
})

test("a flight ends at the place, facing the way it asks", async () => {
  const camera = new Camera()
  camera.stand({ at: [0, 2, 0], look: [0, 0] })
  const arrival = camera.fly([[0, 8, -20], [30, 10, -40]], [270, -10])
  for (let i = 0; i < 400 && camera.flight; i++) camera.step(1 / 60)
  await arrival

  assert.ok(distance(camera.at, [30, 10, -40]) < 0.01)
  assert.ok(Math.abs(turnBetween(camera.yaw, 270)) < 0.01)
  assert.ok(Math.abs(camera.pitch + 10) < 0.01)
})

test("a projected point can be picked again", () => {
  const camera = new Camera()
  camera.resize(800, 600)
  camera.stand({ at: [3, 2, 1], look: [40, 5] })
  const target = [30, 9, -28], { x, y } = camera.project(target)
  const { from, along } = camera.ray(x, y), far = distance(from, target)

  assert.ok(distance(from.map((value, i) => value + along[i] * far), target) < 0.01)
})

test("the stands close into a ring with no jumps", () => {
  for (const out of [0, 20, 40]) {
    for (let i = 0; i < 400; i++) assert.ok(distance(ring(i / 400, out), ring((i + 1) / 400, out)) < 4)
  }
})

test("every exit leads to a place and lights a zone that some part builds", () => {
  const built = new Structure({ materials: skins.ascii.names, aspect: 0.6,
    viewpoints: Object.values(stadium.places).map(({ stand }) => stand) })
  for (const { name, options, build } of stadium.parts) built.part(name, options, build)

  for (const [place, { exits }] of Object.entries(stadium.places)) {
    for (const [destination, zone] of Object.entries(exits)) {
      assert.ok(stadium.places[destination], `${place} leads to unknown ${destination}`)
      assert.ok(built.zones.has(zone), `${place} needs the zone ${zone}`)
    }
  }
})

test("every skin covers every material", () => {
  for (const [name, skin] of Object.entries(skins)) {
    assert.deepEqual(skins.ascii.names.filter(material => !skin.names.includes(material)), [], name)
  }
})
