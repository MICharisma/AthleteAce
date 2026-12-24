// The ace's own locker, and some of the team's.
const zoneOf = { 5: "own_locker", 7: "lockers", 8: "lockers", 9: "lockers", 10: "lockers" }

export function lockerRoom(build) {
  for (const [x, z, turn, start, count] of [[1, -21.9, 0, 1, 10], [-6.9, -17.4, -90, 11, 6], [7.9, -17.4, 90, 17, 6]]) {
    build.within({ at: [x, 0, z], turn }, () => bank(build, start, count))
  }

  for (const x of [-2.6, 4.6]) {
    build.within({ at: [x, 0, -16.3], turn: 90 }, () => bench(build))
  }
  build.within({ at: [5.9, 0, -13.1], turn: 77 }, () => build.zone("tactics", () => tactics(build)))
  build.within({ at: [-2.8, 0, -13] }, () => balls(build))
  crest(build)
  clock(build)
  for (const x of [-3.6, 1, 5.6]) {
    for (const z of [-13.8, -19.4]) {
      build.surface("lamp", { from: [x - 1, 3.32, z - 0.13], across: [2, 0, 0], up: [0, 0, 0.26], finest: 0.125 })
      build.light([x, 2.95, z], { power: 1.2, reach: 4.7 })
    }
  }
}

function bank(build, start, count) {
  const width = count * 1.3
  const finest = 0.125
  build.surface("wood", { from: [-width / 2, 0, 0], across: [width, 0, 0], up: [0, 2.95, 0], shade: 0.55, finest })
  for (const y of [0.44, 2.46, 2.88]) {
    build.box("wood", { from: [-width / 2, y, 0], size: [width, 0.09, y < 1 ? 1 : 0.67], finest,
      faces: ["front", y < 1 ? "top" : "bottom"], shade: 1.6 })
  }
  for (let i = 0; i <= count; i++) {
    const x = i * 1.3 - width / 2
    build.box("wood", { from: [x - 0.055, 0, 0], size: [0.11, 2.95, 0.66], faces: ["front", "left", "right"], finest, shade: 1.5 })
    if (i === count) break
    const number = start + i, hang = () => build.within({ at: [x + 0.65, 0, 0] }, () => kit(build, number))
    zoneOf[number] ? build.zone(zoneOf[number], hang) : hang()
  }
}

function kit(build, number) {
  const label = String(number).padStart(2, "0")
  const colour = number % 5 === 0 ? "cloth" : "jersey"
  const panel = (material, x, y, z, w, h) => build.surface(material, {
    from: [x, y, z], across: [w, 0, 0], up: [0, h, 0], finest: 0.125
  })
  panel("signboard", -0.59, 2.55, 0.6, 1.18, 0.33)
  build.text("lettering", label, { at: [0, 2.54, 0.65], size: 0.35, align: "center" })
  build.line("rail", [[0, 2.46, 0.35], [0, 2.27, 0.35], [-0.36, 2.12, 0.35], [0.36, 2.12, 0.35], [0, 2.27, 0.35]], { normal: [0, 0, 1] })
  panel(colour, -0.33, 1.04, 0.39, 0.66, 1.11)
  for (const side of [-1, 1]) {
    build.surface(colour, { from: [side < 0 ? -0.59 : 0.33, 1.7, 0.39], across: [0.26, -side * 0.11, 0], up: [0, 0.36, 0], finest: 0.125 })
    build.box({ top: "steel", rest: "signboard" }, { from: [side * 0.13 - 0.09, 0.53, 0.34], size: [0.18, 0.16, 0.46], finest: 0.125 })
    panel("cloth", side * 0.13 - 0.09, 0.54, 0.82, 0.18, 0.05)
  }
  panel("signboard", -0.26, 1.3, 0.43, 0.52, 0.52)
  build.text("lettering", label, { at: [0, 1.35, 0.47], size: 0.41, align: "center" })
  panel("cloth", -0.33, 1.05, 0.42, 0.66, 0.06)
}

function bench(build) {
  for (const z of [-0.28, 0.02]) {
    build.box("wood", { from: [-2, 0.48, z], size: [4, 0.12, 0.26], finest: 0.125, shade: 1.5 })
  }
  for (const x of [-1.65, 1.65]) {
    build.box("steel", { from: [x, 0, -0.24], size: [0.14, 0.48, 0.48], finest: 0.125 })
  }
  for (const [x, colour] of [[-1.6, "screen"], [-1.25, "cloth"], [1.2, "paint"]]) {
    build.column(colour, { at: [x, 0.6, 0.13], radius: 0.09, height: 0.34 })
    build.column("neon", { at: [x, 0.94, 0.13], radius: 0.05, height: 0.08 })
  }
}

function tactics(build) {
  for (const x of [-1.2, 1.2]) {
    build.box("steel", { from: [x, 0, -0.08], size: [0.08, 2.75, 0.16], finest: 0.125 })
  }
  build.box("wood", { from: [-1.6, 0.78, -0.06], size: [3.2, 1.98, 0.12], finest: 0.125 })
  build.surface("signboard", { from: [-1.51, 0.87, 0.09], across: [3.02, 0, 0], up: [0, 1.8, 0] })
  build.light([0, 2.4, 1.6], { reach: 3, power: 0.85 })
  const line = points => build.line("chalk", points.map(([x, y]) => [x, y, 0.13]), { normal: [0, 0, 1] })
  line([[-1.38, 1.02], [1.38, 1.02], [1.38, 2.53], [-1.38, 2.53], [-1.38, 1.02]])
  line([[0, 1.02], [0, 2.53]])
  for (const [x, y] of [[-1.08, 1.36], [-0.55, 2.05], [0.24, 1.53]]) {
    build.text("lettering_accent", "X", { at: [x, y - 0.14, 0.16], size: 0.3, align: "center" })
    build.text("neon", "O", { at: [x + 0.72, y - 0.25, 0.16], size: 0.3 })
    line([[x + 0.1, y], [x + 0.6, y + 0.31], [x + 0.43, y + 0.31]])
    line([[x + 0.6, y + 0.31], [x + 0.56, y + 0.13]])
  }
}

function balls(build) {
  for (const [x, y, z] of [[0, 0, 0], [0.44, 0, 0], [0.22, 0, -0.38], [0.22, 0.36, -0.13], [0.8, 0, -0.38]]) {
    build.patch((u, v) => (Math.floor(u * 4) + Math.floor(v * 5)) % 3 ? "cloth" : "signboard", {
      width: 1.38, height: 0.69, facets: 12,
      shape: (u, v) => {
        const radius = 0.22 * Math.sin(v * Math.PI)
        return [x + radius * Math.sin(2 * Math.PI * u), y + 0.22 - 0.22 * Math.cos(v * Math.PI), z + radius * Math.cos(2 * Math.PI * u)]
      }
    })
  }
}

function crest(build) {
  const up = [0, 0, -1]
  build.sign("lettering_accent", "A", { at: [1, 0.04, -14.5], height: 3.6, up })
  for (const radius of [2.3, 2.5]) {
    build.line("chalk", Array.from({ length: 48 }, (_, i) => {
      const a = i * Math.PI / 24
      return [1 + radius * Math.sin(a), 0.04, -16.3 + radius * Math.cos(a)]
    }), { closed: true })
  }
}

function clock(build) {
  build.box("signboard", { from: [3, 1.5, -9.17], size: [3.4, 1, 0.17], finest: 0.125 })
  build.text("neon", "19:45", { at: [4.7, 1.55, -9.21], across: [-1, 0, 0], size: 0.93, align: "center" })
}
