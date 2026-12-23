import { around, CONCOURSE, EDGE, LOWER, OPENINGS, ring, ROOF, slope, UPPER } from "stadium/layout"

const perimeter = around(0)
const half = EDGE.x - EDGE.corner
const end = EDGE.z - EDGE.corner
const sides = ["north", "east", "south", "west"]
const boards = ["ONE MORE REP", "HOME CROWD", "GAME NIGHT", "KNOW THE NAMES"]
const { tunnel, service, seats, booth, concessions, boxOffice } = OPENINGS
const { floor, ceiling } = CONCOURSE

// Split straight runs at the jambs. Along a bend the same angle covers more metres in each row.
function runs(gaps = []) {
  const spans = []
  sides.forEach((side, i) => {
    const radius = i % 2 ? end : half
    const openings = gaps.filter(gap => gap.side === side)
    const edges = [-radius, ...openings.flatMap(gap => gap.x || gap.z), radius].sort((a, b) => a - b)
    for (const [index, left] of edges.slice(0, -1).entries()) {
      const right = edges[index + 1]
      const gap = openings.find(gap => (gap.x || gap.z)[0] === left)
      spans.push(run(i / 4 + left / perimeter, right - left, false, gap))
    }
    spans.push(run(i / 4 + radius / perimeter, Math.PI * EDGE.corner / 2, true))
  })
  return spans
}

function run(start, length, bend, gap) {
  return {
    gap, bend,
    width: out => length * (bend ? 1 + out / EDGE.corner : 1),
    point: (u, out, y) => ring(start + u * length / perimeter, out, y)
  }
}

function band(build, span, material, [a, bottom], [b, top], options = {}) {
  const width = span.width((a + b) / 2)
  build.patch(material, {
    width, height: Math.hypot(b - a, top - bottom), finest: 0.5,
    facets: span.bend ? 40 : 1,
    shape: (u, v) => span.point(u, a + (b - a) * v, bottom + (top - bottom) * v),
    ...options
  })
}

function rim(build, span, material, out, y, shade = 1) {
  const steps = span.bend ? 24 : 1
  build.line(material, Array.from({ length: steps + 1 }, (_, i) => span.point(i / steps, out, y)), { shade })
}

export function bowl(build) {
  front(build)
  terraces(build, LOWER, [tunnel, service, seats])
  terraces(build, UPPER, [booth])
  concourse(build)
  for (const span of runs()) canopy(build, span)
}

function front(build) {
  let index = 0
  for (const span of runs([service, tunnel])) {
    if (span.gap) continue
    band(build, span, "signboard", [0, 0], [0, LOWER.rise[0]])
    rim(build, span, "rail", 0, LOWER.rise[0])
    const count = Math.ceil(span.width(0) / 14)
    for (let i = 0; i < count; i++) {
      const center = (i + 0.5) / count
      const [x, , z] = span.point(center, 0, 0)
      // Keep the copy beside the two dugouts.
      const behindBench = Math.abs(z) === EDGE.z && Math.abs(x + 8 * Math.sign(z)) < 8
      const middle = behindBench ? center + (1 - Math.abs(x)) / span.width(0) : center
      const word = behindBench ? "ALL IN" : boards[index++ % boards.length]
      const size = Math.min(1.05, (span.width(0) / count - 0.5) / (word.length * 0.6))
      if (size < 0.55) continue
      for (const [j, letter] of [...word].entries()) {
        const u = middle + (j - (word.length - 1) / 2) * size * 0.6 / span.width(0)
        const at = span.point(u, -0.08, (1.2 - size) / 2)
        const across = span.point(u + 0.001, -0.08, at[1]).map((v, k) => v - at[k])
        build.text(index % 2 ? "lettering" : "lettering_accent", letter, { at, across, size, align: "center" })
      }
    }
  }
}

function terraces(build, deck, gaps) {
  const [start, finish] = deck.out
  const step = (finish - start) / deck.rows
  for (const span of runs(gaps)) {
    const { gap, point } = span
    const ranges = gap ? [[start, gap.out[0]], [gap.out[1], finish]] : [[start, finish]]
    for (const [a, b] of ranges) {
      if (b <= a) continue
      band(build, span, "concrete_dark", [a, slope(deck, a)], [b, slope(deck, b)], { finest: 2, shade: 0.35 })
    }
    if (gap) {
      const [a, b] = gap.out
      for (const u of [0, 1]) {
        build.line("rail", [point(u, a, slope(deck, a) + 0.12), point(u, b, slope(deck, b) + 0.12)])
      }
      rim(build, span, "strut", b, slope(deck, b))
    }
    const sections = Math.max(1, Math.round(span.width(start) / 16))
    for (let row = 0; row < deck.rows; row++) {
      const out = start + step * (row + 0.5)
      if (gap && out >= gap.out[0] && out <= gap.out[1]) continue
      seatRow(build, deck, span, sections, row, out)
    }
  }
}

function seatRow(build, deck, span, sections, row, out) {
  const y = slope(deck, out)
  const { point } = span
  const nearRail = deck === LOWER && row >= deck.rows - 3
  const lastRow = deck === LOWER && row === deck.rows - 1
  const width = span.width(out) / sections
  const count = Math.round(width / 0.59)
  for (let section = 0; section < sections; section++) {
    const accent = (section + (deck === LOWER ? 1 : 0)) % 3 === 1
    const density = (deck === LOWER ? 0.97 : 0.67) - row * 0.018 + build.random() * 0.14
    for (let i = 0; i < count; i++) {
      const u = (section + (i + 0.5) / count) / sections
      if (i === 0 || i === count - 1) {
        const lit = row % 5 === 2
        build.node(lit ? "rail" : "strut", point(u, out, y + 0.08), { size: lastRow ? 0.24 : lit ? 0.9 : 0.54 })
        continue
      }
      const fan = build.random() < density && !lastRow
      const material = fan ? "fan" : "seat"
      const [x, , z] = point(u, out, y)
      const stripe = deck === UPPER && z > EDGE.z + out - 0.01 && Math.abs(row - 3 - Math.abs(x) * 0.48) < 2.5
      const colour = accent && build.random() < 0.42
      build.node(stripe ? "seat_accent" : material + (colour ? "_accent" : ""),
        [x, y + (fan && !stripe ? 0.4 + build.random() * 0.12 : 0.28), z],
        { size: stripe ? 0.72 : nearRail ? 0.24 : 0.56, shade: stripe ? 1.6 : fan ? 0.56 : 0.38 })
    }
  }
}

function concourse(build) {
  const [front, back] = CONCOURSE.out
  for (const span of runs([concessions, boxOffice])) {
    if (!span.gap) {
      band(build, span, "concrete", [back, floor], [back, ceiling], { finest: 0.25 })
      band(build, span, "warning", [back - 0.05, floor + 1.9], [back - 0.05, floor + 3.1], { shade: 2, coarsest: 1 })
    }
  }
  for (const span of runs()) {
    band(build, span, "tile", [front, floor], [back, floor], { finest: 0.25, shade: 0.65 })
    band(build, span, "concrete_dark", [back, ceiling], [UPPER.out[0], ceiling], { finest: 0.25 })
    band(build, span, "concrete_dark", [front, floor], [front, floor + 0.8], { bothSides: true, finest: 0.25 })
    rim(build, span, "rail", front, floor + 1)
    rim(build, span, "strut", front, floor + 0.46)
    const bays = span.bend ? 7 : span.width(front) > 50 ? 9 : 5
    for (let i = 0; i < bays; i++) {
      const u = i / bays
      build.column("steel", { at: span.point(u, front + 0.6, floor), radius: 0.33, height: ceiling - floor, finest: 0.25 })
      for (const offset of [0, 0.25, 0.5, 0.75]) {
        build.line("strut", [floor, floor + 1].map(y => span.point(u + offset / bays, front, y)))
      }
      const lamp = span.point(u + 0.5 / bays, front + 3, ceiling - 0.48)
      build.light(lamp, { power: 1, reach: 6 })
      build.node("lamp", lamp, { size: 0.65 })
      build.patch("warning", {
        width: 4, height: 0.44, finest: 0.25, coarsest: 0.5, bothSides: true, shade: 1.6,
        shape: (s, t) => span.point(u + (0.3 + s * 0.4) / bays, front + 3, ceiling - 0.44 * t)
      })
    }
  }
  for (const span of runs([booth])) {
    if (span.gap) continue
    band(build, span, "screen", [UPPER.out[0], ceiling], [UPPER.out[0], UPPER.rise[0] + 0.45])
  }
}

function canopy(build, span) {
  const [lip, back] = ROOF.out
  const y = ROOF.height
  const top = UPPER.out[1]
  band(build, span, "concrete_dark", [top, UPPER.rise[1]], [top, y], { finest: 1 })
  band(build, span, "steel", [back, y], [lip, y], { finest: 2, shade: 0.52 })
  rim(build, span, "rail", lip, y)
  rim(build, span, "strut", lip, y - 2.3)
  const bays = Math.round(span.width(lip) / 12)
  for (let i = 0; i < bays; i++) {
    const u = i / bays
    build.line("strut", [span.point(u, top, UPPER.rise[1]), span.point(u, top, y), span.point(u, lip, y - 2.3), span.point(u, lip, y)])
    build.line("strut", Array.from({ length: 5 }, (_, j) => span.point(u + j / 4 / bays, lip, y - (j % 2) * 2.3)))
  }
}
