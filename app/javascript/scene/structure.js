import { add, clamp, cross, distance, dot, length, normalize, rotate, scale, sequence, subtract } from "scene/math"

// How far away a node of a given size can be before a coarser one replaces it,
// in multiples of its size. The stage draws nodes of size s between about
// REACH * s / 2 and REACH * s from the eye, so marks keep a steady size on
// screen at any distance. The stage reads this constant too.
export const REACH = 60
const FADE = 1.18

// What block signs are traced from. The stage loads it before building.
export const DISPLAY = '700 128px "Big Shoulders"'

export const FLAT = 0
export const FACING = 1
export const AXIS = 2
export const FINEST = 4
export const COARSEST = 8
export const BOTH_SIDES = 16

const FACES = {
  front: ([x, y, z], [w, h, d]) => [[x, y, z + d], [w, 0, 0], [0, h, 0]],
  back: ([x, y, z], [w, h]) => [[x + w, y, z], [-w, 0, 0], [0, h, 0]],
  left: ([x, y, z], [, h, d]) => [[x, y, z], [0, 0, d], [0, h, 0]],
  right: ([x, y, z], [w, h, d]) => [[x + w, y, z + d], [0, 0, -d], [0, h, 0]],
  top: ([x, y, z], [w, h, d]) => [[x, y + h, z + d], [w, 0, 0], [0, 0, -d]],
  bottom: ([x, y, z], [w, , d]) => [[x, y, z], [w, 0, 0], [0, 0, d]]
}

// Records what is where: nodes (small marks spread over surfaces) and a hull
// (the dark solid behind them, which hides whatever is further back). It names
// materials and leaves how they look to a Skin.
export class Structure {
  constructor({ materials, aspect, viewpoints }) {
    this.materials = materials
    this.aspect = aspect
    this.viewpoints = viewpoints
    this.zones = new Map()
    this.parts = []
    this.origin = [0, 0, 0]
    this.turn = 0
  }

  // Everything built inside shares lights. `ambient` is the light that reaches
  // every surface; `lights` adds shared lights such as the floodlights.
  part(name, { at = [0, 0, 0], turn = 0, ambient = 0.3, lights = [] }, build) {
    this.current = { name, ambient, lights: [...lights], nodes: [], hull: [] }
    this.random = sequence([...name].reduce((sum, letter) => sum * 31 + letter.charCodeAt(0) | 0, 7))
    this.within({ at, turn }, build)
    const part = pack(this.current)
    this.parts.push(part)
    this.current = null
    return part
  }

  // Build in a local frame: `at` becomes the origin and `turn` spins it.
  within({ at = [0, 0, 0], turn = 0 }, build) {
    const { origin, turn: outer } = this
    this.origin = this.point(at)
    this.turn = outer + turn
    build(this)
    this.origin = origin
    this.turn = outer
  }

  // Marks everything built inside as one glowing, tappable zone.
  zone(name, build) {
    const zone = this.zones.get(name) || { index: this.zones.size + 1, ...emptyBounds() }
    this.zones.set(name, zone)
    this.zoned = zone
    build(this)
    this.zoned = null
  }

  light(at, { power = 0.8, reach = 12 } = {}) {
    this.current.lights.push({ at: this.point(at), power, reach })
  }

  // A flat parallelogram. Looking at its face, `across` runs to the right and
  // `up` runs up, both starting at the `from` corner. For a floor, `up` runs
  // away from the viewer. `holes` are [x, y, width, height] in metres.
  surface(material, { from, across, up, holes = [], ...options }) {
    const width = length(across), height = length(up)
    const [right, rise] = [scale(across, 1 / width), scale(up, 1 / height)]
    for (const [x, y, w, h] of around(width, height, holes)) {
      const corner = add(from, add(scale(right, x), scale(rise, y)))
      this.patch(material, {
        width: w, height: h, offset: [x, y],
        shape: (u, v) => add(corner, add(scale(right, u * w), scale(rise, v * h))), ...options
      })
    }
  }

  // A curved surface. `shape(u, v)` returns a point for u and v from 0 to 1;
  // `width` and `height` are its approximate size in metres. `material` and
  // `shade` can be functions of the position in metres along each side. A null
  // material leaves a gap. `facets` is the least number of flat pieces the hull
  // is cut into along its width.
  patch(material, { shape, width, height, offset = [0, 0], shade = 1, finest = 1 / 16, coarsest = 4, bothSides = false, hull = true, facets = 1 }) {
    const at = (u, v) => this.point(shape(u, v))
    const pick = typeof material === "function" ? material : () => material
    const brightness = typeof shade === "function" ? shade : () => shade
    const frame = (u, v) => {
      const e = 1e-3, du = u > 0.5 ? -e : e, dv = v > 0.5 ? -e : e
      const here = at(u, v)
      const across = normalize(scale(subtract(at(u + du, v), here), Math.sign(du)))
      const rise = normalize(scale(subtract(at(u, v + dv), here), Math.sign(dv)))
      const normal = normalize(cross(across, rise))
      return { here, across, up: cross(normal, across), normal }
    }
    if (hull) this.#hull(pick, brightness, frame, width, height, offset, facets)

    coarsest = Math.max(finest, Math.min(coarsest, octave(Math.max(width, height) / 2)))
    for (let size = coarsest; size >= finest; size /= 2) {
      const columns = Math.max(1, Math.round(width / (size * this.aspect))), rows = Math.max(1, Math.round(height / size))
      for (let left = 0; left < columns; left += 16) {
        for (let base = 0; base < rows; base += 16) {
          const right = Math.min(columns, left + 16), top = Math.min(rows, base + 16)
          const middle = at((left + right) / 2 / columns, (base + top) / 2 / rows)
          const radius = distance(middle, at(left / columns, base / rows)) * 1.2 + size
          if (size < coarsest && this.#nearest(middle) - radius > REACH * FADE * size) continue

          for (let column = left; column < right; column++) {
            for (let row = base; row < top; row++) {
              const u = (column + 0.5) / columns, v = (row + 0.5) / rows
              const x = offset[0] + u * width, y = offset[1] + v * height
              const name = pick(x, y)
              if (!name) continue
              const near = this.#nearest(at(u, v))
              if (size < coarsest && near > REACH * FADE * size) continue
              const last = size / 2 < finest || near > REACH * FADE * size / 2
              const { here, across, up, normal } = frame(u, v)
              this.#mark(name, here, across, up, normal, size, brightness(x, y),
                FLAT | (last ? FINEST : 0) | (size === coarsest ? COARSEST : 0) | (bothSides ? BOTH_SIDES : 0))
            }
          }
        }
      }
    }
  }

  // `from` is the corner with the smallest x, y and z. `material` is one name,
  // or a name per face with an optional `rest`.
  box(material, { from, size, faces = ["front", "back", "left", "right", "top"], ...options }) {
    for (const face of faces) {
      const name = typeof material === "string" ? material : material[face] || material.rest
      if (!name) continue
      const [corner, across, up] = FACES[face](from, size)
      this.surface(name, { from: corner, across, up, ...options })
    }
  }

  // An upright cylinder or cone standing on `at`.
  column(material, { at, radius, top = radius, height, ...options }) {
    this.patch(material, {
      width: Math.PI * (radius + top), height, facets: 12,
      shape: (u, v) => {
        const angle = u * 2 * Math.PI, r = radius + (top - radius) * v
        return [at[0] + r * Math.sin(angle), at[1] + height * v, at[2] + r * Math.cos(angle)]
      }, ...options
    })
  }

  // A run of marks through the points, for rails, cables, frames and painted
  // lines. It has no hull, so it never hides what is behind it.
  line(material, points, { shade = 1, finest = 1 / 16, coarsest = 2, closed = false, normal = [0, 1, 0] } = {}) {
    const path = (closed ? [...points, points[0]] : points).map(point => this.point(point))
    const facing = normalize(rotate(normal, this.turn))
    for (let i = 1; i < path.length; i++) {
      const [a, b] = [path[i - 1], path[i]]
      const span = distance(a, b), across = normalize(subtract(b, a))
      const largest = Math.max(finest, Math.min(coarsest, octave(span)))
      for (let size = largest; size >= finest; size /= 2) {
        const count = Math.max(1, Math.round(span / (size * this.aspect)))
        for (let n = 0; n < count; n++) {
          if (n % 32 === 0 && size < largest) {
            const run = Math.min(32, count - n) / count
            const middle = add(a, scale(subtract(b, a), n / count + run / 2))
            if (this.#nearest(middle) - run * span / 2 > REACH * FADE * size) { n += 31; continue }
          }
          const here = add(a, scale(subtract(b, a), (n + 0.5) / count))
          const near = this.#nearest(here)
          if (size < largest && near > REACH * FADE * size) continue
          const last = size / 2 < finest || near > REACH * FADE * size / 2
          this.#mark(material, here, across, normalize(cross(facing, across)), facing, size, shade,
            AXIS | (last ? FINEST : 0) | (size === largest ? COARSEST : 0))
        }
      }
    }
  }

  // Readable characters, one mark each. `at` is the left end of the baseline,
  // or its middle when centred, and `size` is the character height.
  text(material, string, { at, across = [1, 0, 0], up = [0, 1, 0], size = 0.25, align = "left", shade = 1 }) {
    const right = normalize(across), rise = normalize(up), advance = size * 0.6
    const start = align === "center" ? -string.length * advance / 2 : align === "right" ? -string.length * advance : 0
    const [worldRight, worldUp] = [rotate(right, this.turn), rotate(rise, this.turn)]
    ;[...string].forEach((character, i) => {
      if (character === " ") return
      const here = this.point(add(at, add(scale(right, start + (i + 0.5) * advance), scale(rise, size / 2))))
      this.#mark(material, here, worldRight, worldUp, normalize(cross(worldRight, worldUp)), size, shade,
        FLAT | FINEST | COARSEST, character.charCodeAt(0))
    })
  }

  // Block lettering built out of marks, `height` metres tall, in the display
  // face. `at` is the bottom of the first letter, or the middle when centred.
  sign(material, string, { at, across = [1, 0, 0], up = [0, 1, 0], height = 1, align = "center", shade = 1, font = DISPLAY }) {
    const right = normalize(across), rise = normalize(up)
    const letters = lettering(string, font)
    const width = height * letters.width / letters.height
    const start = align === "center" ? -width / 2 : align === "right" ? -width : 0
    const [worldRight, worldUp] = [rotate(right, this.turn), rotate(rise, this.turn)]
    const normal = normalize(cross(worldRight, worldUp))
    // Fewer rows than 14 close the gaps in an S, which then reads as an 8.
    const sizes = [28, 14].map(rows => height / rows)
    sizes.forEach((size, level) => {
      const columns = Math.round(width / (size * this.aspect)), rows = Math.round(height / size)
      for (let column = 0; column < columns; column++) {
        for (let row = 0; row < rows; row++) {
          const u = (column + 0.5) / columns, v = (row + 0.5) / rows
          if (letters.ink(u, v, 1 / columns, 1 / rows) < 0.6) continue
          const here = this.point(add(at, add(scale(right, start + u * width), scale(rise, v * height))))
          this.#mark(material, here, worldRight, worldUp, normal, size, shade, FLAT | (level ? COARSEST : FINEST))
        }
      }
    })
  }

  // One free-standing mark that always turns to the viewer, such as a person,
  // a ball or a bulb.
  node(material, at, { size = 0.5, shade = 1 } = {}) {
    this.#mark(material, this.point(at), [1, 0, 0], [0, 1, 0], null, size, shade,
      FACING | FINEST | COARSEST)
  }

  point(local) {
    return add(this.origin, rotate(local, this.turn))
  }

  #nearest(point) {
    let nearest = Infinity
    for (const viewpoint of this.viewpoints) nearest = Math.min(nearest, distance(viewpoint, point))
    return nearest
  }

  #index(name) {
    const index = this.materials.indexOf(name)
    if (index < 0) throw new Error(`Unknown material: ${name}`)
    return index
  }

  #mark(material, at, across, up, normal, size, shade, kind, character = 0) {
    if (this.zoned) reachTo(this.zoned, at)
    this.current.nodes.push({
      material: this.#index(material), at, across, up, normal, size, shade, kind, character,
      zone: this.zoned?.index || 0, seed: this.random()
    })
  }

  #hull(pick, brightness, frame, width, height, offset, facets) {
    const columns = clamp(Math.ceil(width / 3), facets, 160), rows = clamp(Math.ceil(height / 3), 1, 24)
    const { hull } = this.current
    const corner = (column, row) => {
      const u = column / columns, v = row / rows
      const { here, normal } = frame(u, v)
      if (this.zoned) reachTo(this.zoned, here)
      return { at: here, normal, zone: this.zoned?.index || 0,
        shade: brightness(offset[0] + u * width, offset[1] + v * height) }
    }
    const grid = Array.from({ length: columns + 1 }, (_, column) =>
      Array.from({ length: rows + 1 }, (_, row) => corner(column, row)))
    for (let column = 0; column < columns; column++) {
      for (let row = 0; row < rows; row++) {
        const name = pick(offset[0] + (column + 0.5) / columns * width, offset[1] + (row + 0.5) / rows * height)
        if (!name) continue
        const material = this.#index(name)
        const [a, b, c, d] = [grid[column][row], grid[column + 1][row], grid[column][row + 1], grid[column + 1][row + 1]]
        for (const point of [a, b, c, c, b, d]) hull.push({ ...point, material })
      }
    }
  }
}

const octave = size => 2 ** Math.floor(Math.log2(size))

const emptyBounds = () => ({ low: [Infinity, Infinity, Infinity], high: [-Infinity, -Infinity, -Infinity] })

function reachTo(bounds, point) {
  bounds.low = bounds.low.map((value, i) => Math.min(value, point[i]))
  bounds.high = bounds.high.map((value, i) => Math.max(value, point[i]))
}

// Split a rectangle into the pieces left around its holes.
function around(width, height, holes) {
  if (!holes.length) return [[0, 0, width, height]]
  const edges = (start, span, limit) => [...new Set([0, limit, ...holes.flatMap(hole => [hole[start], hole[start] + hole[span]])])]
    .filter(edge => edge >= 0 && edge <= limit).sort((a, b) => a - b)
  const xs = edges(0, 2, width), ys = edges(1, 3, height), pieces = []
  for (let i = 1; i < xs.length; i++) {
    let open = null
    for (let j = 1; j < ys.length; j++) {
      const x = (xs[i - 1] + xs[i]) / 2, y = (ys[j - 1] + ys[j]) / 2
      if (holes.some(([hx, hy, w, h]) => x > hx && x < hx + w && y > hy && y < hy + h)) {
        open = null
      } else if (open) {
        open[3] = ys[j] - open[1]
      } else {
        open = [xs[i - 1], ys[j - 1], xs[i] - xs[i - 1], ys[j] - ys[j - 1]]
        pieces.push(open)
      }
    }
  }
  return pieces
}

const drawn = new Map()
function lettering(string, font) {
  const key = font + string
  if (drawn.has(key)) return drawn.get(key)
  const canvas = document.createElement("canvas")
  const context = canvas.getContext("2d", { willReadFrequently: true })
  context.font = font
  const box = context.measureText(string)
  const width = canvas.width = Math.ceil(box.width), height = canvas.height = Math.ceil(box.actualBoundingBoxAscent + box.actualBoundingBoxDescent)
  context.font = font
  context.fillText(string, 0, box.actualBoundingBoxAscent)
  const pixels = context.getImageData(0, 0, width, height).data
  const letters = {
    width, height,
    // How much of the cell around (u, v) is covered, from 0 to 1.
    ink(u, v, across, up) {
      let sum = 0
      for (let i = -2; i <= 2; i++) {
        for (let j = -2; j <= 2; j++) {
          const x = clamp(Math.floor((u + i / 5 * across) * width), 0, width - 1)
          const y = clamp(Math.floor((1 - v + j / 5 * up) * height), 0, height - 1)
          sum += pixels[(y * width + x) * 4 + 3]
        }
      }
      return sum / (25 * 255)
    }
  }
  drawn.set(key, letters)
  return letters
}

const NODE_BYTES = 32
const HULL_BYTES = 16

// Bake the part's lights into its marks, sort the marks into nearby chunks of
// one size, and pack everything for the graphics card.
function pack({ name, ambient, lights, nodes, hull }) {
  const lit = ({ at, normal, shade }) => {
    let light = ambient
    for (const lamp of lights) {
      const ray = subtract(lamp.at, at), far = length(ray)
      if (far > lamp.reach) continue
      const slant = normal ? Math.max(0, 0.25 + 0.75 * dot(normal, ray) / (far || 1)) : 0.8
      light += lamp.power * slant * (1 - (far / lamp.reach) ** 2)
    }
    return clamp(light * shade, 0, 1)
  }

  const cell = ({ at, size }) => {
    const tile = Math.max(8, size * 32)
    return `${size}|${at.map(value => Math.floor(value / tile)).join()}`
  }
  const cells = new Map()
  for (const node of nodes) {
    const key = cell(node)
    if (!cells.has(key)) cells.set(key, [])
    cells.get(key).push(node)
  }

  const nodeData = new ArrayBuffer(nodes.length * NODE_BYTES)
  const [floats, signed, bytes] = [new Float32Array(nodeData), new Int8Array(nodeData), new Uint8Array(nodeData)]
  const chunks = []
  let n = 0
  for (const group of cells.values()) {
    const bounds = emptyBounds()
    const chunk = { start: n, count: group.length, size: group[0].size, finest: false, coarsest: false }
    for (const node of group) {
      const byte = n * NODE_BYTES
      floats.set(node.at, n * 8)
      floats[n * 8 + 3] = node.size
      signed.set(node.across.map(value => Math.round(value * 127)), byte + 16)
      signed.set(node.up.map(value => Math.round(value * 127)), byte + 20)
      bytes.set([node.material, Math.round(lit(node) * 255), Math.floor(node.seed * 256), node.character], byte + 24)
      bytes.set([node.kind, node.zone], byte + 28)
      if (node.kind & FINEST) chunk.finest = true
      if (node.kind & COARSEST) chunk.coarsest = true
      reachTo(bounds, node.at)
      n++
    }
    chunk.middle = scale(add(bounds.low, bounds.high), 0.5)
    chunk.radius = distance(bounds.low, bounds.high) / 2 + chunk.size
    chunks.push(chunk)
  }

  const hullData = new ArrayBuffer(hull.length * HULL_BYTES)
  const [positions, looks] = [new Float32Array(hullData), new Uint8Array(hullData)]
  hull.forEach((corner, i) => {
    positions.set(corner.at, i * 4)
    looks.set([corner.material, Math.round(lit(corner) * 255), corner.zone], i * HULL_BYTES + 12)
  })
  return { name, nodeData, chunks, nodeCount: nodes.length, hullData, hullCount: hull.length }
}
