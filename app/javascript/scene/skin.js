// A Skin decides what every material looks like. Its marks can be characters,
// images or functions that draw on a tile, so the same structure can be drawn
// in ASCII, in solid pixels or in pictures.
//
//   new Skin({
//     aspect: 0.6,                       // tile width over height
//     font: '600 {size}px "JetBrains Mono"',
//     base: { hull: "#0e1319" },         // defaults for every material
//     materials: {
//       turf: { marks: " .,:;i", colours: ["--color-play"], lean: 0.8 },
//       seat: { marks: [{ image: "/seat.png" }], tint: 0 },
//       lamp: { marks: [(context, width, height) => { ... }], glow: 1 }
//     }
//   })
//
// Material settings:
//   marks    from the darkest to the brightest. The light on a node picks one.
//   strokes  what lines are drawn with: across, rising, upright and falling.
//   spot     what a lone node is drawn with, when `marks` don't suit one.
//   colours  up to three CSS colours or custom properties, mixed at random.
//   hull     the colour of the solid behind the marks.
//   lean     0 lies flat on its surface, 1 turns to face the viewer.
//   grain    how much neighbouring marks vary.
//   scale    mark size against the space it has.
//   tint     1 paints the mark in `colours`, 0 keeps an image's own colours.
//   glow     0 to 1, light the material gives off by itself.
//   lively   how many times a second the marks change.
const MATERIAL = { marks: "#", strokes: "-/|\\", colours: ["#ffffff"], hull: "#0c1016", lean: 0, grain: 0.3, scale: 1, tint: 1, glow: 0, lively: 0 }
const HEIGHT = 96
const RAMP = 16
export const COLUMNS = 6 + RAMP / 4
const TEXT = Array.from({ length: 95 }, (_, i) => String.fromCharCode(32 + i))

export class Skin {
  constructor({ aspect = 0.6, font = "600 {size}px monospace", base = {}, materials }) {
    this.aspect = aspect
    this.font = font
    this.materials = Object.fromEntries(Object.entries(materials).map(([name, look]) => [name, { ...MATERIAL, ...base, ...look }]))
    this.names = Object.keys(materials)
  }

  // Draw every tile and resolve every colour against the element's styles.
  // Tiles 0 to 94 are always the printable characters, so signs stay readable
  // in any skin.
  async paint(element) {
    await document.fonts.load(this.font.replace("{size}", "64"))
    const tiles = [...TEXT]
    const layer = mark => {
      if (!tiles.includes(mark)) tiles.push(mark)
      return tiles.indexOf(mark)
    }
    const colour = palette(element)
    const table = new Float32Array(this.names.length * COLUMNS * 4)
    this.names.forEach((name, row) => {
      const look = this.materials[name]
      const marks = [...look.marks].slice(0, RAMP).map(layer)
      const colours = [0, 1, 2].map(i => colour(look.colours[i % look.colours.length]))
      const ramp = Array.from({ length: RAMP }, (_, i) => marks[Math.min(i, marks.length - 1)])
      table.set([
        ...colours[0], marks.length, ...colours[1], look.lean, ...colours[2], look.tint,
        ...colour(look.hull), look.glow, look.lively, look.scale, look.grain, look.spot ? layer(look.spot) : -1, ...[...look.strokes].map(layer), ...ramp
      ], row * COLUMNS * 4)
    })
    const width = Math.round(HEIGHT * this.aspect)
    const images = await Promise.all(tiles.map(mark => mark.image ? picture(mark.image) : null))
    return { table, rows: this.names.length, width, height: HEIGHT, tiles: tiles.map((mark, i) => this.#tile(images[i] || mark, width)) }
  }

  #tile(mark, width) {
    const canvas = document.createElement("canvas")
    canvas.width = width
    canvas.height = HEIGHT
    const context = canvas.getContext("2d")
    context.fillStyle = context.strokeStyle = "#fff"
    if (typeof mark === "function") {
      mark(context, width, HEIGHT)
    } else if (typeof mark === "string") {
      context.font = this.font.replace("{size}", HEIGHT)
      context.textAlign = "center"
      context.textBaseline = "alphabetic"
      context.fillText(mark, width / 2, HEIGHT * 0.76)
    } else {
      const fit = Math.min(width / mark.width, HEIGHT / mark.height)
      context.drawImage(mark, (width - mark.width * fit) / 2, (HEIGHT - mark.height * fit) / 2, mark.width * fit, mark.height * fit)
    }
    return canvas
  }
}

// Browsers report computed colours in several notations, so read back a pixel.
export function palette(element) {
  const probe = element.appendChild(document.createElement("i"))
  probe.hidden = true
  const context = Object.assign(document.createElement("canvas"), { width: 1, height: 1 }).getContext("2d", { willReadFrequently: true })
  const known = new Map()
  queueMicrotask(() => probe.remove())
  return value => {
    if (!known.has(value)) {
      probe.style.color = value.startsWith("--") ? `var(${value})` : value
      context.fillStyle = getComputedStyle(probe).color
      context.fillRect(0, 0, 1, 1)
      known.set(value, [...context.getImageData(0, 0, 1, 1).data].slice(0, 3).map(channel => channel / 255))
    }
    return known.get(value)
  }
}

async function picture(source) {
  const image = new Image()
  image.crossOrigin = "anonymous"
  image.src = source
  await image.decode()
  return image
}
