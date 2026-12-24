const inward = [-1, 0, 0]
const sides = [-1, 1]

export function booth(build) {
  shell(build)
  controlRoom(build)
  desk(build)
}

function shell(build) {
  build.box({ top: "carpet", bottom: "concrete_dark", rest: "steel" }, {
    from: [-7.4, 0, -7.5], size: [14.8, 0.1, 7.7], finest: 0.125,
    faces: ["top", "bottom", "front", "left", "right", "back"]
  })
  build.box({ bottom: "concrete_dark", rest: "steel" }, {
    from: [-7.4, 3.75, -7.5], size: [14.8, 0.25, 7.5], finest: 0.25,
    faces: ["top", "bottom", "front", "left", "right", "back"]
  })
  build.box("concrete_dark", { from: [-7.4, 0.1, -7.5], size: [14.8, 3.65, 0.2], finest: 0.25 })
  for (const side of sides) {
    build.box("steel", { from: [side * 7.3 - 0.1, 0.1, -7.3], size: [0.2, 3.65, 7.4], finest: 0.25 })
    for (const z of [-6, -3.5, -1]) {
      build.line("strut", [[7.15 * side, 0.1, z], [7.15 * side, 3.73, z], [0, 3.73, z]], { coarsest: 0.25 })
    }
    build.within({ at: [side * 7.1, 1.24, -4.7], turn: side * 90 }, () => {
      build.box("signboard", { from: [-1.52, 0, -0.09], size: [3.04, 1.36, 0.12], finest: 0.125 })
      build.text("lettering", "BROADCAST", { at: [0, 0.73, 0.05], size: 0.43, align: "center" })
      build.text("lettering_accent", "STUDIO 01", { at: [0, 0.24, 0.05], size: 0.28, align: "center" })
    })
    build.light([side * 1.4, 2.8, -1.7], { reach: 4, power: 0.95 })
    build.line("lamp", [[side * 0.6, 3.7, -1.7], [side * 3, 3.7, -1.7]], { coarsest: 0.25 })
  }

  // Leave the flight path through the centre pane open.
  build.zone("booth", () => {
    build.box("steel", { from: [-7.4, 0.1, -0.1], size: [14.8, 0.52, 0.3], finest: 0.125 })
    build.box("signboard", { from: [-7.4, 2.58, -0.1], size: [14.8, 1.42, 0.64], finest: 0.25 })
    for (const x of [-7.2, -4.8, -2.4, 2.4, 4.8, 7.2]) {
      build.box("steel", { from: [x - 0.05, 0.62, -0.05], size: [0.1, 1.96, 0.15], finest: 0.125 })
      build.line("rail", [[x, 0.62, 0.12], [x, 2.58, 0.12]], { coarsest: 0.25 })
    }
    build.line("rail", [[-7.4, 0.62, 0.21], [7.4, 0.62, 0.21]], { coarsest: 0.25 })
    build.text("neon", "ON AIR", { at: [0, 2.4, 0.59], size: 1.72, align: "center" })
    for (const side of sides) {
      for (let i = 0; i < 14; i++) {
        const x = side * (3.2 + i * 0.29), h = 0.12 + 0.29 * Math.abs(Math.sin(i * 0.78))
        build.line("lettering_accent", [[x, 3.34 - h, 0.58], [x, 3.34 + h, 0.58]])
      }
    }
  })
}

function controlRoom(build) {
  build.light([0, 2.7, -5.5], { power: 0.8, reach: 5 })
  build.light([5.3, 2.6, -6], { power: 0.65, reach: 3 })
  build.box("steel", { from: [4.45, 0.1, -7.29], size: [1.4, 2.5, 0.08], finest: 0.125 })
  build.box("glass", { from: [4.7, 1.45, -7.2], size: [0.9, 0.84, 0.05] })
  build.line("rail", [[4.58, 1.12, -7.12], [4.92, 1.12, -7.12]])
  build.text("lettering", "EXIT", { at: [5.15, 2.74, -7.2], size: 0.22, align: "center" })
  for (let i = 0; i < 12; i++) {
    const a = i * Math.PI / 6
    build.node("lettering", [-4.3 + Math.sin(a) * 0.63, 2.26 + Math.cos(a) * 0.63, -7.16], { size: 0.13 })
  }
  build.line("neon", [[-4.61, 2.43, -7.14], [-4.3, 2.26, -7.14], [-4.07, 2.71, -7.14]])
  build.sign("neon", "ON AIR", { at: [0, 2.94, -7.1], height: 0.49 })
  for (let i = 0; i < 12; i++) {
    const x = (i % 4 - 1.5) * 1.52, y = 0.42 + Math.floor(i / 4) * 0.83
    build.box({ front: "screen", rest: "steel" }, { from: [x - 0.7, y, -7.26], size: [1.4, 0.72, 0.14], finest: 0.125 })
    build.text("lettering", "CAM " + (i + 1), { at: [x - 0.62, y + 0.49, -7.08], size: 0.13 })
    build.line(i % 3 ? "rail" : "lettering_accent", Array.from({ length: 11 }, (_, j) =>
      [x - 0.6 + j * 0.12, y + 0.1 + build.random() * 0.32, -7.07]))
  }
}

function desk(build) {
  build.box({ top: "wood", rest: "steel" }, { from: [-5, 0.66, -1.67], size: [10, 0.1, 1.32], finest: 0.125 })
  build.line("rail", [[-5, 0.75, -1.68], [5, 0.75, -1.68]])
  for (const x of [-4.9, -2.6, 2.6, 4.8]) {
    build.box("steel", { from: [x, 0.1, -1.6], size: [0.1, 0.56, 1.2], finest: 0.125 })
  }
  mixer(build)
  for (const side of sides) {
    const x = side * 1.55
    build.within({ at: [x, 0.1, -2.2] }, () => {
      build.column("steel", { at: [0, 0, 0], radius: 0.08, height: 0.46 })
      build.box("seat", { from: [-0.34, 0.46, -0.32], size: [0.68, 0.12, 0.64] })
      build.box("seat", { from: [-0.34, 0.58, -0.32], size: [0.68, 0.72, 0.1] })
      build.line("rail", [[-0.32, 1.31, -0.26], [0.32, 1.31, -0.26]])
    })
    build.zone(side > 0 ? "program" : "preview", () => monitor(build, x, side > 0 ? "PROGRAM" : "PREVIEW"))
    side > 0 ? build.zone("microphone", () => microphone(build, side)) : microphone(build, side)
    build.within({ at: [x, 0.76, -1.4], turn: side * 12 }, () => {
      build.box("paper", { from: [-0.2, 0, -0.22], size: [0.4, 0.015, 0.44] })
      build.text("signboard", "LINEUP", { at: [0, 0.025, 0.12], across: inward, up: [0, 0, 1], align: "center", size: 0.08 })
      for (const z of [-0.14, -0.06, 0.02]) build.line("signboard", [[-0.15, 0.03, z], [0.15, 0.03, z]])
    })
    build.column("cloth", { at: [side * 1.01, 0.76, -1.46], radius: 0.07, top: 0.1, height: 0.22 })
    build.column("pipe", { at: [side * 1.01, 0.96, -1.46], radius: 0.105, height: 0.04 })
    headset(build, side * 2.28)
  }
}

function monitor(build, x, title) {
  build.box("steel", { from: [x - 0.06, 0.76, -0.8], size: [0.12, 0.22, 0.1] })
  build.box({ back: "screen", rest: "steel" }, { from: [x - 0.55, 0.94, -0.85], size: [1.1, 0.64, 0.1] })
  build.text("lettering", title, { at: [x, 1.35, -0.87], across: inward, size: 0.14, align: "center" })
  for (let i = 0; i < 10; i++) {
    const u = x - 0.45 + i * 0.1
    build.line("lettering_accent", [[u, 1.01, -0.87], [u, 1.05 + build.random() * 0.23, -0.87]])
  }
}

function microphone(build, side) {
  const arm = [[1, 0.76, -1], [1, 1.08, -1], [0.56, 1.53, -1.29], [0.74, 1.35, -1.63]]
  for (const dy of [0, 0.04]) build.line("rail", arm.map(([x, y, z]) => [side * x, y + dy, z]))
  for (const [x, y, z] of arm) build.node("steel", [x * side, y, z], { size: 0.11 })
  build.column("steel", { at: [side * 0.74, 1.15, -1.63], radius: 0.075, height: 0.23 })
  build.column("neon", { at: [side * 0.74, 1.28, -1.63], radius: 0.08, height: 0.045 })
  build.column("cloth", { at: [side * 0.74, 1.1, -1.63], radius: 0.055, top: 0.08, height: 0.09 })
}

function headset(build, x) {
  build.line("rail", Array.from({ length: 13 }, (_, i) => {
    const angle = Math.PI * i / 12
    return [x + 0.18 * Math.cos(angle), 0.86 + 0.26 * Math.sin(angle), -1.32]
  }))
  for (const side of sides) {
    build.box("steel", { from: [x + side * 0.18 - 0.05, 0.76, -1.4], size: [0.1, 0.19, 0.16] })
  }
}

function mixer(build) {
  build.box("signboard", { from: [-0.65, 0.76, -1.66], size: [1.3, 0.08, 0.92] })
  for (let i = 0; i < 12; i++) {
    const x = (i - 5.5) * 0.1
    for (const [j, material] of ["screen", "lettering_accent", "warning"].entries()) {
      build.node(material, [x, 0.91, -0.84 - j * 0.12], { size: 0.09 })
    }
    build.line("strut", [[x, 0.85, -1.24], [x, 0.85, -1.59]])
    const z = -1.25 - build.random() * 0.32
    build.line(i > 9 ? "neon" : "lamp", [[x - 0.035, 0.88, z], [x + 0.035, 0.88, z]])
  }
}
