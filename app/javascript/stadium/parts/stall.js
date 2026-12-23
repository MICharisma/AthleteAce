// The concourse supplies the floor in front of the hatches.
export function stall(build, openings, material) {
  build.surface(material, {
    from: [-12, 0, 0], across: [24, 0, 0], up: [0, 3.9, 0],
    holes: openings.map(([x, width]) => [12 + x - width / 2, 1, width, 1.65])
  })
  build.surface("tile", { from: [-12, 0, 0], across: [24, 0, 0], up: [0, 0, -4], finest: 0.25 })
  build.surface("concrete_dark", { from: [-12, 3.9, -4], across: [24, 0, 0], up: [0, 0, 4], finest: 0.25 })
  build.surface("tile", { from: [-12, 0, -4], across: [24, 0, 0], up: [0, 3.9, 0], finest: 0.25 })
  for (const side of [-1, 1]) {
    build.surface("steel", { from: [12 * side, 0, -4], across: [0, 0, 4], up: [0, 3.9, 0], bothSides: true })
  }
  for (const [x, width] of openings) {
    build.box({ top: "tile", rest: "steel" }, { from: [x - width / 2 - 0.1, 0.91, -0.6], size: [width + 0.2, 0.09, 1.12] })
    build.line("rail", [[x - width / 2, 1, 0.53], [x + width / 2, 1, 0.53]])
  }
}

// Face the field above the queue, leaving the flight path clear between panels.
export function markers(build, material, count) {
  const step = 8 / count
  for (const side of [-10, 2]) {
    for (let i = 0; i < count; i++) {
      const x = side + i * step
      const width = step * (count === 1 ? 1 : 0.65)
      build.surface(material, {
        from: [x, 2.55, 8.85], across: [width, 0, 0], up: [0, 1.35, 0],
        finest: 0.125, coarsest: 1, shade: 5
      })
      build.surface("steel", {
        from: [x + width, 2.55, 8.81], across: [-width, 0, 0], up: [0, 1.35, 0], shade: 2
      })
      build.line("rail", [[x, 2.55, 8.84], [x + width, 2.55, 8.84]])
    }
  }
}
