import { FIELD, EDGE } from "stadium/layout"

const [halfLength, halfWidth] = [FIELD.length / 2, FIELD.width / 2]
const STRIPE = FIELD.length / 18

export function field(build) {
  const stripe = x => Math.floor((x - EDGE.x + halfLength) / STRIPE) % 2
  const track = (x, y) => Math.abs(x - EDGE.x) > halfLength + 3 || Math.abs(y - EDGE.z) > halfWidth + 3
  build.surface((x, y) => {
    if (track(x, y)) return "track"
    return stripe(x) ? "turf" : "turf_dark"
  }, {
    from: [-EDGE.x, 0, EDGE.z], across: [2 * EDGE.x, 0, 0], up: [0, 0, -2 * EDGE.z], finest: 1 / 8,
    shade: (x, y) => track(x, y) ? 0.8 : stripe(x) ? 1.1 : 0.7
  })

  const chalk = (points, options) => build.line("chalk", points.map(([x, z]) => [x, 0.04, z]), options)
  const box = (west, east, depth) => [[west, -depth], [east, -depth], [east, depth], [west, depth]]
  chalk(box(-halfLength, halfLength, halfWidth), { closed: true })
  chalk([[0, -halfWidth], [0, halfWidth]])
  for (const side of [-1, 1]) {
    const end = side * halfLength, spot = end - side * 11
    chalk(box(end, end - side * 16.5, 20.15))
    chalk(box(end, end - side * 5.5, 9.15))
    const limit = Math.acos(5.5 / 9.15)
    chalk(arc(9.15, -limit, limit, 18).map(([x, z]) => [spot - side * x, z]))
    build.node("chalk", [spot, 0.06, 0], { size: 0.65 })
    build.within({ at: [end, 0, 0], turn: side * 90 }, goal)
    for (const edge of [-1, 1]) {
      const touch = edge * halfWidth
      chalk(arc(1, 0, Math.PI / 2, 6).map(([x, z]) => [end - side * x, touch - edge * z]))
      build.line("rail", [[end, 0, touch], [end, 1.65, touch]], { coarsest: 0.5 })
      build.surface("flag", {
        from: [end, 1.15, touch], across: [side * 0.7, 0, -edge * 0.2], up: [0, 0.5, 0],
        bothSides: true, finest: 0.25
      })
    }
    const bench = () => build.within({ at: [8 * side, 0, -39 * side], turn: side === 1 ? 0 : 180 }, dugout)
    side === 1 ? build.zone("dugout", bench) : bench()
  }
  build.zone("pitch", () => {
    for (const radius of [9.15, 8.9, 0.6, 0.42]) chalk(arc(radius), { shade: 1.3 })
    ball(build)
  })
  trainingKit(build)
}

function arc(radius, start = 0, end = Math.PI * 2, steps = 48) {
  return Array.from({ length: steps + 1 }, (_, i) => {
    const angle = start + i / steps * (end - start)
    return [radius * Math.cos(angle), radius * Math.sin(angle)]
  })
}

function ball(build) {
  const radius = 0.125
  // Separate latitude bands give the hull a curved silhouette even at this scale.
  for (let band = 0; band < 8; band++) {
    const latitude = Math.PI * (band + 0.5) / 8
    const width = 2 * Math.PI * radius * Math.sin(latitude)
    build.patch(x => {
      const panel = Math.cos(10 * Math.PI * x / width + Math.floor(band / 2) * Math.PI)
      return band === 0 || band === 7 || (panel > 0.35 && band !== 1 && band !== 6) ? "signboard" : "lettering"
    }, {
      width, height: Math.PI * radius / 8, facets: 12, finest: 1 / 32, coarsest: 1 / 32,
      shape: (u, v) => {
        const angle = u * 2 * Math.PI, polar = Math.PI * (band + v) / 8
        const r = radius * Math.sin(polar)
        return [r * Math.sin(angle), radius * (1 - Math.cos(polar)), r * Math.cos(angle)]
      }
    })
  }
}

function goal(build) {
  const frame = { coarsest: 0.5, shade: 1.4 }
  const net = { coarsest: 0.25, finest: 0.25, shade: 0.52 }
  build.line("chalk", [[-3.66, 0, 0], [-3.66, 2.44, 0], [3.66, 2.44, 0], [3.66, 0, 0]], frame)
  for (let i = -9; i <= 9; i++) {
    const x = 3.66 * i / 9
    build.line("rail", [[x, 2.44, 0], [x, 2.44, -1], [x, 0, -2]], net)
  }
  for (const x of [-3.66, 3.66]) {
    for (const z of [-0.35, -0.7, -1]) {
      build.line("rail", [[x, 0, z], [x, 2.44, z]], net)
    }
  }
  for (let i = 0; i <= 6; i++) {
    const y = 2.44 * i / 6, z = -2 + i / 6
    build.line("rail", [[-3.66, y, 0], [-3.66, y, z], [3.66, y, z], [3.66, y, 0]], net)
  }
}

function dugout(build) {
  build.line("chalk", [[-6, 0.04, -1], [-6, 0.04, 4], [6, 0.04, 4], [6, 0.04, -1]], { coarsest: 0.5 })
  build.box("signboard", { from: [-5, 0, -1.1], size: [10, 2.2, 0.2], finest: 0.5 })
  build.box({ front: "paint", rest: "steel" }, { from: [-5, 2.2, -1.1], size: [10, 0.22, 2.25], finest: 0.5 })
  for (const x of [-5, 5]) {
    build.line("rail", [[x, 0, 1.1], [x, 2.2, 1.1], [x, 2.2, -1], [x, 0, -1]], { coarsest: 0.25 })
  }
  for (let x = -4; x <= 4; x++) {
    build.box("seat", { from: [x - 0.39, 0, -0.5], size: [0.78, 0.5, 0.8], finest: 0.25 })
    build.box("seat_accent", { from: [x - 0.39, 0.5, -0.5], size: [0.78, 0.72, 0.2], finest: 0.25 })
  }
}

function trainingKit(build) {
  for (const x of [-12, -10, -8, -6, -4]) {
    build.column("neon", { at: [x, 0, -35], radius: 0.21, top: 0.04, height: 0.48, finest: 0.125 })
  }
  build.box("steel", { from: [-4, 0, -37], size: [0.84, 0.32, 0.46], finest: 0.125 })
  for (let i = 0; i < 4; i++) {
    build.column("jersey", { at: [-3.9 + 0.2 * i, 0.32, -36.8], radius: 0.08, height: 0.26, finest: 0.125 })
  }
  build.box({ top: "seat", rest: "signboard" }, { from: [-6, 0, -37], size: [1.1, 0.55, 0.6], finest: 0.125 })
  build.line("warning", [[-5.8, 0.02, -36.37], [-5.8, 0.75, -36.37], [-5.1, 0.75, -36.37],
    [-5.1, 0.02, -36.37]], { coarsest: 0.125 })
}
