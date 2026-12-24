const finest = 0.125
const hazard = (x, y) => Math.floor((x + y) * 3) % 2 ? "warning" : "signboard"

export function utility(build) {
  overhead(build)
  build.within({ at: [-16, 0, -21.8] }, () => build.zone("breakers", () => breakers(build)))
  build.within({ at: [-21, 0, -19] }, () => build.zone("boiler", () => boiler(build)))
  build.within({ at: [-14.4, 0, -16.3], turn: 54 }, () => mower(build))
  build.within({ at: [-7.1, 0, -17.4], turn: 90 }, () => build.zone("tools", () => tools(build)))
  for (const [x, z] of [[-22, -14], [-21, -14], [-22, -13], [-10, -20], [-9, -20]]) {
    barrel(build, x, z)
  }
  for (const [x, z] of [[-21, -16], [-17.9, -18.6], [-13, -14], [-9, -17], [-22, -12]]) {
    lamp(build, x, z)
  }
  for (const x of [-18.6, -14.4]) {
    build.surface(hazard, { from: [x, 0.025, -9], across: [0.3, 0, 0], up: [0, 0, -11], finest })
  }
}

function overhead(build) {
  for (const x of [-23, -18.8, -11]) {
    build.box("steel", { from: [x, 3.85, -22], size: [1, 0.64, 13], faces: ["bottom", "left", "right"], finest: 0.25 })
    for (const z of [-20, -17, -14, -11]) {
      build.line("rail", [[x, 4.5, z], [x, 3.8, z], [x + 1, 3.8, z], [x + 1, 4.5, z]], { normal: [0, 0, 1], finest })
    }
  }
  for (const z of [-21, -20.45, -12.5]) {
    build.box("pipe", { from: [-25, 3.43, z], size: [18, 0.28, 0.28], faces: ["bottom", "front", "back"], finest, shade: 2 })
    for (const x of [-23, -19, -15, -11, -8]) {
      build.box("steel", { from: [x, 3.38, z - 0.05], size: [0.16, 0.38, 0.38], finest })
    }
  }
}

function lamp(build, x, z) {
  build.column("steel", { at: [x, 3.1, z], radius: 0.06, height: 1.4, finest })
  build.column("warning", { at: [x, 3, z], radius: 0.35, top: 0.13, height: 0.24, finest })
  build.column("lamp", { at: [x, 2.59, z], radius: 0.18, height: 0.41 })
  for (const dx of [-0.15, 0, 0.15]) {
    build.line("strut", [[x + dx, 3, z + 0.19], [x + dx, 2.57, z + 0.19], [x + dx, 2.57, z - 0.19], [x + dx, 3, z - 0.19]], { normal: [1, 0, 0] })
  }
  build.light([x, 2.55, z], { power: 1.25, reach: 4.8 })
}

function breakers(build) {
  build.box("steel", { from: [-2.5, 0, 0], size: [5, 3.1, 0.6], finest })
  build.text("lettering", "MAIN POWER", { at: [0, 2.53, 0.65], size: 0.48, align: "center" })
  for (const x of [-1.58, 0, 1.58]) {
    build.surface("signboard", { from: [x - 0.7, 0.38, 0.63], across: [1.4, 0, 0], up: [0, 2.1, 0], finest })
    for (let row = 0; row < 5; row++) {
      const y = 0.65 + row * 0.39
      build.box("steel", { from: [x - 0.5, y, 0.64], size: [0.54, 0.16, 0.18], finest })
      build.node(row === 3 ? "neon" : "screen", [x + 0.34, y + 0.1, 0.69], { size: 0.44 })
    }
  }
  build.surface(hazard, { from: [-2.5, 0.02, 0.62], across: [5, 0, 0], up: [0, 0.27, 0], finest })
}

function boiler(build) {
  build.column("steel", { at: [0, 0, 0], radius: 1.38, height: 2.7, finest })
  build.column("steel", { at: [0, 2.7, 0], radius: 1.38, top: 0.25, height: 0.6, finest })
  build.column("pipe", { at: [0, 3.3, 0], radius: 0.25, height: 1.2, finest })
  for (const y of [0.24, 2.46]) build.column("warning", { at: [0, y, 0], radius: 1.42, height: 0.18, finest })
  build.text("lettering", "B-01", { at: [0, 1.65, 1.44], size: 0.54, align: "center" })
  build.line("pipe", [[0, 0.87, 1.3], [0, 0.87, 1.67], [-2.5, 0.87, 1.67], [-2.5, 3.55, 1.67]], { normal: [0, 0, 1], finest: 0.25, shade: 2 })
  build.node("neon", [0, 0.87, 1.78], { size: 1.2 })
}

function mower(build) {
  build.box("warning", { from: [-0.87, 0.29, -1.2], size: [1.74, 0.46, 2.45], finest })
  build.box("paint", { from: [-0.72, 0.75, 0.17], size: [1.44, 0.62, 1.1], finest })
  build.box("signboard", { from: [-0.52, 0.79, 1.28], size: [1.04, 0.46, 0.05], finest })
  for (const side of [-1, 1]) {
    build.node("lamp", [side * 0.54, 1.23, 1.35], { size: 0.32 })
    for (const z of [-0.77, 0.79]) {
      build.patch("concrete_dark", { width: 2.7, height: 0.4, facets: 12, finest,
        shape: (u, v) => [side * 0.9 + v * 0.4 - 0.2, 0.43 + 0.43 * Math.sin(u * Math.PI * 2), z + 0.43 * Math.cos(u * Math.PI * 2)] })
      build.patch("steel", { width: 2.7, height: 0.43, facets: 12, finest,
        shape: (u, v) => [side * 1.1, 0.43 + 0.43 * v * Math.sin(u * Math.PI * 2), z + side * 0.43 * v * Math.cos(u * Math.PI * 2)] })
    }
  }
  build.box("seat", { from: [-0.55, 0.76, -1], size: [1.1, 0.2, 0.86], finest })
  build.box("seat", { from: [-0.55, 0.96, -1], size: [1.1, 0.83, 0.18], finest })
  build.line("rail", [[0, 0.75, 0], [0, 1.46, -0.1]], { normal: [0, 0, 1] })
  build.line("rail", Array.from({ length: 16 }, (_, i) => {
    const angle = i * Math.PI / 8
    return [0.36 * Math.cos(angle), 1.46 + 0.12 * Math.sin(angle), -0.1 + 0.31 * Math.sin(angle)]
  }), { closed: true })
  build.box("paint", { from: [-1.38, 0.06, 1.18], size: [2.76, 0.26, 0.66], finest })
}

function tools(build) {
  build.light([0, 2.4, 2], { reach: 4, power: 0.7 })
  build.surface("concrete", { from: [-3, 0.6, 0], across: [6, 0, 0], up: [0, 2.6, 0], finest })
  for (const x of [-2.5, -1.8, -1.1, -0.4]) {
    build.box("warning", { from: [x - 0.06, 0.87, 0.12], size: [0.12, 1.55, 0.12], finest })
    build.box("steel", { from: [x - 0.25, 2.42, 0.08], size: [0.56, 0.32, 0.22], finest })
  }
  build.line("pipe", [[2.51, 1.85, 0.15], [2.51, 0.42, 0.15], [2.25, 0.23, 0.15]], { finest, normal: [0, 0, 1] })
  for (const radius of [0.6, 0.78, 0.96]) {
    build.line("pipe", Array.from({ length: 32 }, (_, i) => [1.55 + radius * Math.cos(i * Math.PI / 16),
      1.85 + radius * Math.sin(i * Math.PI / 16), 0.15]), { closed: true, normal: [0, 0, 1], finest, shade: 2 })
  }
}

function barrel(build, x, z) {
  build.column("pipe", { at: [x, 0, z], radius: 0.42, height: 1.16, finest })
  for (const y of [0.2, 0.89, 1.12]) build.column("steel", { at: [x, y, z], radius: 0.44, height: 0.08, finest })
  build.column("steel", { at: [x, 1.2, z], radius: 0.44, top: 0, height: 0.01, finest })
}
