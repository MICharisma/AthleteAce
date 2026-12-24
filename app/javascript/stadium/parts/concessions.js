import { markers, stall } from "stadium/parts/stall"

export function concessions(build) {
  stall(build, [[-3.35, 4.6], [3.35, 4.6]], "wood")
  build.box("signboard", { from: [-6, 2.85, 0], size: [12, 1.05, 0.8] })
  build.light([0, 3.6, 2.2], { power: 1.1, reach: 3.6 })
  build.zone("concessions", () => {
    markers(build, "neon", 5)
    build.sign("neon", "SNACK BAR", { at: [0, 2.99, 0.84], height: 0.8 })
    for (const side of [-1, 1]) awning(build, side)
  })
  build.zone("menu", () => menu(build))
  kitchen(build)
  popcorn(build)
  grill(build)
  drinks(build)
  for (const x of [-4.2, -1.22, 1.24, 4.3]) pendant(build, x)
  for (const x of [-3.9, 3.9]) queue(build, x)
  build.light([-4.8, 2.5, 3], { power: 0.7, reach: 2.7 })
  fan(build, -3.52, 1.28, "jersey", "08")
  fan(build, -4.32, 1.92, "cloth", "12")
}

function awning(build, side) {
  for (let i = 0; i < 12; i++) {
    const x = (side < 0 ? -6 : 0) + i * 0.5
    const fabric = i % 2 ? "cloth" : "neon"
    build.surface(fabric, { from: [x, 2.65, 1.18], across: [0.5, 0, 0], up: [0, 0.29, -1.18], bothSides: true })
    build.surface(fabric, { from: [x, 2.46, 1.18], across: [0.5, 0, 0], up: [0, 0.19, 0] })
  }
  for (let i = 0; i < 10; i++) {
    build.node("lamp", [side * (2.65 + i * 0.33), 3.4, 0.85], { size: 0.15 })
  }
}

function menu(build) {
  build.box("signboard", { from: [-0.96, 1, 0], size: [1.92, 1.55, 0.13] })
  build.text("warning", "MENU", { at: [0, 2.21, 0.16], align: "center", size: 0.26 })
  const items = ["HOT DOG", "PRETZEL", "POPCORN", "NACHOS", "LEMONADE"]
  items.forEach((item, i) => {
    const y = 1.96 - i * 0.21
    build.text("lettering", item, { at: [-0.8, y, 0.16], size: 0.19 })
    build.text("warning", ["$5", "$4", "$3", "$6", "$3"][i], { at: [0.56, y, 0.16], size: 0.19 })
  })
}

function kitchen(build) {
  for (const side of [-1, 1]) {
    const x = side * 3.35
    build.light([x, 2.8, -2], { power: 0.7, reach: 3 })
    build.box("steel", { from: [x - 2.5, 0, -4], size: [5, 1.1, 1], finest: 0.25 })
    for (const y of [1.65, 2.25]) {
      build.box("strut", { from: [x - 2, y, -4], size: [4, 0.08, 0.6] })
      for (let i = 0; i < 8; i++) {
        build.column(i % 3 ? "paper" : "warning", { at: [x - 1.8 + i * 0.36, y + 0.08, -3.65], radius: 0.13, height: 0.3 })
      }
    }
    for (let i = 0; i < 3; i++) {
      const cup = side * (3.05 + i * 0.22)
      build.column("paper", { at: [cup, 1, 0.16], radius: 0.06, top: 0.1, height: 0.46 - i * 0.09 })
      build.column("neon", { at: [cup, 1.1, 0.16], radius: 0.085, height: 0.07 })
    }
  }
  for (const [x, material] of [[1.3, "neon"], [1.47, "warning"]]) {
    build.column(material, { at: [x, 1, 0.34], radius: 0.07, height: 0.24 })
    build.column(material, { at: [x, 1.24, 0.34], radius: 0.07, top: 0.01, height: 0.12 })
  }
}

function popcorn(build) {
  build.box("neon", { from: [-2.68, 1, -0.3], size: [1.18, 0.14, 0.78] })
  build.box("pipe", { from: [-2.72, 1.91, -0.33], size: [1.26, 0.28, 0.84] })
  build.text("lamp", "POPCORN", { at: [-2.09, 1.93, 0.54], size: 0.23, align: "center" })
  for (const x of [-2.63, -1.55]) {
    build.line("neon", [[x, 1.14, 0.45], [x, 1.91, 0.45]])
  }
  build.light([-2.1, 1.85, 0.5], { power: 1.2, reach: 1.3 })
  build.column("warning", { at: [-2.09, 1.7, 0], radius: 0.2, top: 0.27, height: 0.21 })
  for (let i = 0; i < 230; i++) {
    const dx = build.random() - 0.5
    build.node("food", [-2.09 + dx, 1.16 + build.random() * (0.49 - Math.abs(dx) * 0.53), build.random() * 0.61 - 0.21], { size: 0.09 })
  }
}

function drinks(build) {
  build.box("steel", { from: [3.48, 1, -0.88], size: [1.5, 1.01, 0.49] })
  build.box("signboard", { from: [3.44, 1.72, -0.46], size: [1.58, 0.31, 0.31] })
  build.text("warning", "LEMONADE", { at: [4.23, 1.75, -0.11], size: 0.24, align: "center" })
  for (const x of [3.73, 4.23, 4.73]) {
    build.box("warning", { from: [x - 0.14, 1.52, -0.4], size: [0.28, 0.19, 0.21] })
    build.column("rail", { at: [x, 1.41, -0.26], radius: 0.04, height: 0.11 })
  }
}

function grill(build) {
  build.box("steel", { from: [1.7, 1, -0.25], size: [1.18, 0.16, 0.73] })
  for (let i = 0; i < 6; i++) {
    const x = 1.79 + 0.2 * i
    build.line("rail", [[x, 1.17, -0.2], [x, 1.17, 0.46]])
    build.line("neon", [[x, 1.25, -0.09], [x, 1.25, 0.38]])
  }
  build.text("warning", "HOT DOGS", { at: [2.29, 1, 0.51], align: "center", size: 0.16 })
}

function pendant(build, x) {
  build.line("strut", [[x, 2.27, 0.58], [x, 2.73, 0.58]])
  build.column("warning", { at: [x, 2.12, 0.58], radius: 0.25, top: 0.06, height: 0.21 })
  build.node("lamp", [x, 2.06, 0.58], { size: 0.21 })
  build.light([x, 2.1, 0.65], { power: 0.85, reach: 3.4 })
}

function queue(build, x) {
  for (const z of [1, 2.6, 4.2]) {
    build.column("steel", { at: [x, 0, z], radius: 0.045, height: 0.94 })
  }
  for (const y of [0.44, 0.94]) build.line("rail", [[x, y, 1], [x, y, 4.2]])
}

function fan(build, x, z, shirt, number) {
  for (const side of [-1, 1]) {
    build.column("steel", { at: [x + side * 0.13, 0, z], radius: 0.09, height: 0.82 })
    build.column(shirt, { at: [x + side * 0.28, 0.82, z], radius: 0.08, height: 0.6 })
  }
  build.column(shirt, { at: [x, 0.76, z], radius: 0.22, top: 0.28, height: 0.72 })
  build.text("lettering", number, { at: [x, 1.05, z + 0.29], size: 0.25, align: "center" })
  build.column("wood", { at: [x, 1.48, z], radius: 0.14, height: 0.26 })
  build.column("neon", { at: [x, 1.7, z], radius: 0.17, top: 0.09, height: 0.11 })
}
