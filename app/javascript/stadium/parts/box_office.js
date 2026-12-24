import { markers, stall } from "stadium/parts/stall"

const windows = [-3, -1, 1, 3]

export function boxOffice(build) {
  stall(build, windows.map(x => [x, 1.75]), "concrete")
  build.box("signboard", { from: [-4.1, 2.65, 0], size: [8.2, 1.25, 0.4] })
  build.light([0, 3.4, 2], { power: 1, reach: 3.8 })
  build.zone("box_office", () => {
    markers(build, "lettering_accent", 1)
    build.sign("lettering_accent", "TICKETS", { at: [0, 2.84, 0.46], height: 0.88 })
    for (const y of [2.7, 3.83]) build.line("lamp", [[-4, y, 0.45], [4, y, 0.45]])
    for (const x of windows) {
      build.line("paint", [[x - 0.88, 1, 0.04], [x - 0.88, 2.65, 0.04], [x + 0.88, 2.65, 0.04], [x + 0.88, 1, 0.04]])
    }
  })
  windows.forEach((x, index) => build.zone(`window_${index + 1}`, () => ticketWindow(build, x, index + 1)))
  for (const x of [-4, -2, 0, 2, 4]) queue(build, x)
  for (const x of [-8, -6.6, -5.2]) turnstile(build, x)
  for (const x of [-10, 7.9, 10.1]) poster(build, x)
  build.zone("ticket", () => ticket(build))
}

function ticketWindow(build, x, number) {
  build.light([x, 2.6, 1.4], { power: 0.65, reach: 3.2 })
  build.light([x, 2, -2.6], { power: 0.38, reach: 3 })
  build.surface((u, v) => (u - v * 0.4 + 2) % 1.72 < 0.32 ? "glass" : null, { from: [x - 0.86, 1.09, 0], across: [1.72, 0, 0], up: [0, 1.56, 0], hull: false, shade: 0.55 })
  build.line("rail", [[x - 0.86, 1.09, 0.02], [x + 0.86, 1.09, 0.02]])
  build.box("signboard", { from: [x - 0.33, 2.04, 0], size: [0.66, 0.61, 0.09] })
  build.sign("lettering", String(number), { at: [x, 2.12, 0.12], height: 0.44 })
  build.box("steel", { from: [x - 0.32, 1, 0.08], size: [0.64, 0.035, 0.37] })
  build.box("screen", { from: [x + 0.4, 1, -0.49], size: [0.37, 0.31, 0.1] })
  build.line("lamp", [[x - 0.65, 2.5, -3.9], [x + 0.65, 2.5, -3.9]])
  if (number === 2 || number === 4) clerk(build, x - 0.48)
  const rim = Array.from({ length: 16 }, (_, i) => {
    const a = i * Math.PI / 8
    return [x + 0.21 * Math.cos(a), 1.57 + 0.21 * Math.sin(a), 0.06]
  })
  build.line("lettering", rim, { closed: true })
  for (const dy of [-0.12, -0.06, 0, 0.06, 0.12]) {
    const half = Math.sqrt(0.028 - dy * dy)
    build.line("rail", [[x - half, 1.57 + dy, 0.06], [x + half, 1.57 + dy, 0.06]])
  }
}

function clerk(build, x) {
  build.light([x, 1.8, -0.2], { reach: 1.15, power: 1.15 })
  build.column("steel", { at: [x, 0.65, -0.85], radius: 0.19, top: 0.29, height: 0.73 })
  build.column("wood", { at: [x, 1.38, -0.85], radius: 0.15, height: 0.3 })
  build.column("paint", { at: [x, 1.61, -0.85], radius: 0.17, top: 0.1, height: 0.15 })
  build.line("cloth", [[x - 0.17, 1.37, -0.64], [x, 1.13, -0.56], [x + 0.17, 1.37, -0.64]])
}

function queue(build, x) {
  for (const z of [0.9, 2.55, 4.2]) {
    build.column("steel", { at: [x, 0, z], radius: 0.18, top: 0.06, height: 0.1 })
    build.column("rail", { at: [x, 0.1, z], radius: 0.045, height: 0.91 })
    build.node("lettering_accent", [x, 1.02, z], { size: 0.18 })
    if (z === 4.2) break
    build.line("jersey", Array.from({ length: 9 }, (_, i) => [x, 0.92 - 0.24 * Math.sin(Math.PI * i / 8), z + 1.65 * i / 8]))
  }
}

function turnstile(build, x) {
  build.light([x, 2.1, 2.9], { power: 0.85, reach: 2.6 })
  build.box("steel", { from: [x - 0.22, 0, 1], size: [0.44, 1.12, 1.35] })
  build.box("paint", { from: [x - 0.22, 1.12, 1], size: [0.44, 0.08, 1.35] })
  build.text("lamp", ">>", { at: [x, 0.77, 2.38], size: 0.24, align: "center" })
  for (let i = 0; i < 3; i++) {
    const a = i * 2 * Math.PI / 3
    build.line("rail", [[x - 0.22, 0.74, 1.72], [x - 0.98, 0.74 + 0.58 * Math.cos(a), 1.72 + 0.58 * Math.sin(a)]])
  }
}

function poster(build, x) {
  build.light([x, 3, 1], { reach: 3 })
  build.box("signboard", { from: [x - 0.88, 0.6, 0], size: [1.76, 2.5, 0.1] })
  build.sign("lettering", "GAME", { at: [x, 2.23, 0.13], height: 0.51 })
  build.sign("lettering_accent", "NIGHT", { at: [x, 1.6, 0.13], height: 0.5 })
  for (let i = 0; i < 6; i++) {
    const start = x - 0.8 + i * 0.23
    build.line("screen", [[start, 0.75, 0.13], [start + 0.44, 1.36, 0.13]])
  }
}

function ticket(build) {
  build.light([5.5, 2.8, 1.4], { reach: 3.6 })
  build.box("signboard", { from: [4.06, 0.79, 0], size: [1.92, 2.71, 0.12] })
  for (const x of [4.09, 5.95]) {
    for (const [bottom, top] of [[0.84, 1.45], [1.69, 3.44]]) {
      build.line("paper", [[x, bottom, 0.15], [x, top, 0.15]])
    }
  }
  for (const y of [0.84, 3.44]) build.line("paper", [[4.09, y, 0.15], [5.95, y, 0.15]])
  build.sign("lettering_accent", "GATE E", { at: [5.02, 2.61, 0.16], height: 0.52 })
  build.text("lettering", "SECTION ROW SEAT", { at: [5.02, 2.16, 0.16], size: 0.17, align: "center" })
  build.text("lamp", "  108   B   14 ", { at: [5.02, 1.78, 0.16], size: 0.19, align: "center" })
  for (let i = 0; i < 11; i++) build.line("paper", [[4.18 + i * 0.16, 1.57, 0.17], [4.26 + i * 0.16, 1.57, 0.17]])
  for (let i = 0; i < 29; i++) {
    if (build.random() < 0.28) continue
    const x = 4.2 + i * 0.06
    build.line("paper", [[x, 0.96, 0.16], [x, 1.36, 0.16]])
  }
}
