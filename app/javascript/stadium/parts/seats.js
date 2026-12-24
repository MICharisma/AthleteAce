const rise = 0.332
const run = 0.8
const sides = [-1, 1]
const flagBearer = (row, col) => Math.abs(col) === 5 && row === 8

export function seats(build) {
  for (let row = 3; row <= 20; row++) {
    build.within({ at: [0, row * rise, -row * run] }, () => {
      tread(build, row)
      for (let col = -14; col <= 14; col++) {
        if ([3, 4].includes(Math.abs(col))) continue
        const x = col * 0.6
        const distance = Math.hypot(x, (row - 12) * run)
        build.within({ at: [x, 0, -0.4] }, () => {
          chair(build, col, distance)
          if (row === 12 && col === 0) snacks(build)
          else if (row === 12 && Math.abs(col) <= 2) return
          else if (row <= 13 && Math.abs(col) < 2) return
          else if (distance < 1.6 || flagBearer(row, col) || build.random() < 0.42) supporter(build, row, col, distance)
        })
      }
    })
  }
  build.zone("seats", () => {
    for (const side of sides) {
      aisle(build, side * 2.1)
      build.line("rail", [[side * 9, 1.92, -2.42], [side * 9, 21 * rise + 0.92, -16.8]])
      for (let row = 3; row <= 21; row += 3) {
        build.line("strut", [[side * 9, row * rise, -row * run], [side * 9, row * rise + 0.92, -row * run]])
      }
    }
    for (const y of [1.15, 1.92]) build.line("rail", [[-9, y, -2.42], [9, y, -2.42]])
    for (let x = -9; x <= 9; x += 1.5) build.line("strut", [[x, 1, -2.42], [x, 1.92, -2.42]])
    build.surface("signboard", { from: [-3.5, 1, -2.41], across: [7, 0, 0], up: [0, 0.9, 0], finest: 0.25 })
    build.text("lettering_accent", "SECTION 112", { at: [0, 1, -2.4], size: 0.94, align: "center" })
  })
}

function tread(build, row) {
  const finest = Math.abs(row - 12) <= 2 ? 0.125 : 0.25
  build.surface("concrete", { from: [-9, 0, 0], across: [18, 0, 0], up: [0, 0, -run], finest })
  build.surface("concrete_dark", { from: [-9, 0, -run], across: [18, 0, 0], up: [0, rise, 0], finest })
  for (const side of sides) {
    build.surface("concrete_dark", { from: [9 * side, 0, 0], across: [0, 0, -run], up: [0, rise, 0], finest: 0.25, bothSides: true })
    const x = side * 2.1
    build.box("concrete", { from: [x - 0.6, 0, -run], size: [1.2, rise / 2, run / 2], faces: ["top", "front", "left", "right"], finest })
    build.line("warning", [[x - 0.6, rise / 2, -0.39], [x + 0.6, rise / 2, -0.39]], { finest })
  }
}

function aisle(build, x) {
  const rail = row => [x, rise * row + 0.92, -row * run]
  build.line("lettering_accent", [rail(3), rail(21)], { coarsest: 0.25 })
  for (let row = 3; row <= 21; row += 2) {
    build.line("rail", [[x, row * rise, -row * run], rail(row)])
    build.node("lamp", rail(row), { size: 0.19 })
  }
  const side = Math.sign(x)
  build.within({ at: [x, rise * 12, -10], turn: side * 90 }, () => {
    build.line("steel", [[0, 0.9, 0], [0, 1.26, 0]])
    build.box("signboard", { from: [-0.54, 1.26, -0.04], size: [1.08, 0.57, 0.08] })
    build.text("lettering", "SECTION 112", { at: [0, 1.59, 0.06], size: 0.15, align: "center" })
    build.text("lettering_accent", "ROW 12", { at: [0, 1.32, 0.06], size: 0.23, align: "center" })
  })
}

function chair(build, col, distance) {
  const material = Math.abs(col) === 2 ? "seat_accent" : "seat"
  if (distance > 2.5) {
    build.surface(material, { from: [-0.25, 0.38, -0.27], across: [0.5, 0, 0], up: [0, 0.54, -0.06], bothSides: true, finest: 0.25 })
    build.line("steel", [[0, 0, -0.27], [0, 0.42, -0.27], [0, 0.42, 0.15]], { finest: 0.25 })
    return
  }
  const finest = distance < 1.2 ? 0.0625 : 0.125
  build.box(material, { from: [-0.23, 0.39, -0.24], size: [0.46, 0.08, 0.45], finest })
  build.box(material, { from: [-0.24, 0.45, -0.31], size: [0.48, 0.5, 0.08], finest, shade: 0.63 })
  for (const side of sides) {
    const x = side * 0.255
    build.line("rail", [[x, 0, -0.17], [x, 0.65, -0.17], [x, 0.65, 0.18]])
    build.node("steel", [x, 0.44, -0.17], { size: 0.1 })
    build.surface("signboard", { from: [-side * 0.11, 0.76, -0.27 + side * 0.05], across: [side * 0.22, 0, 0], up: [0, 0.17, 0] })
    build.text("lettering", String(col + 15), { at: [0, 0.78, -0.27 + side * 0.06], across: [side, 0, 0], size: 0.13, align: "center" })
  }
}

function supporter(build, row, col, distance) {
  const shirt = ["jersey", "steel", "cloth", "seat", "pipe"][(row + Math.abs(col * 3)) % 5]
  const finest = distance < 2 ? 0.0625 : distance < 4 ? 0.125 : 0.25
  const height = 1 + build.random() * 0.16
  const pointing = col === -2 && row === 11
  // Raised arms right beside the viewer would block the view.
  const cheering = pointing || (!flagBearer(row, col) && Math.abs(col) >= 2 && distance > 1.6 && build.random() < 0.32)
  const skin = col % 2 ? "wood" : "paper"
  build.box(shirt, { from: [-0.19, 0.47, -0.17], size: [0.38, height - 0.47, 0.31], finest, shade: 0.72 })
  for (const side of sides) {
    const x = side * 0.13
    build.line("steel", [[x, 0.5, 0.04], [x, 0.5, 0.26], [x, 0.08, 0.27], [x, 0.08, 0.38]], { finest })
    const raised = pointing ? side < 0 : cheering
    const hand = [side * 0.27, raised ? height + 0.47 : 0.69, 0.16]
    build.line(shirt, [[side * 0.18, height - 0.1, 0], [side * 0.27, raised ? height + 0.12 : 0.74, 0], hand], { finest: 0.125 })
    build.node(skin, hand, { size: 0.15 })
  }
  build.box(skin, { from: [-0.12, height, -0.1], size: [0.24, 0.27, 0.23], finest: Math.min(finest, 0.125) })
  build.box(col % 3 ? "steel" : "jersey", { from: [-0.14, height + 0.2, -0.13], size: [0.28, 0.11, 0.35], finest })
  if (distance < 3) build.text("signboard", "o o", { at: [0, height + 0.1, 0.14], size: 0.09, align: "center" })
  if (pointing) {
    build.box("jersey", { from: [-0.36, height + 0.45, 0.1], size: [0.18, 0.32, 0.12] })
    build.box("jersey", { from: [-0.34, height + 0.77, 0.1], size: [0.08, 0.24, 0.12] })
    build.text("lettering", "1", { at: [-0.27, height + 0.51, 0.09], size: 0.19, across: [-1, 0, 0], align: "center" })
  } else if (cheering) {
    build.box("pipe", { from: [-0.37, height + 0.43, 0.12], size: [0.74, 0.15, 0.06], finest })
    for (const side of sides) build.line("cloth", [[side * 0.35, height + 0.51, 0.16], [side * 0.35, height + 0.22, 0.16]])
  } else if (distance < 3) drink(build, [0.27, 0.64, 0.19])
  if (flagBearer(row, col)) col < 0 ? build.zone("flag", () => flag(build)) : flag(build)
}

function flag(build) {
  build.line("rail", [[0.26, 0.64, 0.16], [0.26, 2.6, 0.16]])
  build.surface("flag", { from: [0.26, 2, 0.16], across: [1.05, -0.12, 0], up: [0, 0.6, 0], bothSides: true, finest: 0.125 })
}

function drink(build, at) {
  build.within({ at }, () => {
    build.column("pipe", { at: [0, 0, 0], radius: 0.06, top: 0.09, height: 0.22 })
    build.column("paper", { at: [0, 0.22, 0], radius: 0.095, top: 0, height: 0.03 })
    build.line("rail", [[0, 0.25, 0], [0.03, 0.39, 0]])
  })
}

function snacks(build) {
  drink(build, [0.25, 0.66, 0.12])
  build.box({ top: "food", rest: "paper" }, { from: [-0.71, 0.47, -0.1], size: [0.26, 0.31, 0.23] })
  for (const x of [-0.68, -0.58, -0.48]) build.line("neon", [[x, 0.47, 0.14], [x, 0.78, 0.14]])
  for (let i = 0; i < 32; i++) {
    build.node("food", [-0.7 + build.random() * 0.24, 0.78 + build.random() * 0.08, -0.09 + build.random() * 0.21], { size: 0.07 })
  }
}
