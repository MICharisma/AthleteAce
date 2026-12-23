import { lockerRoom } from "stadium/parts/undercroft/locker_room"
import { utility } from "stadium/parts/undercroft/utility"

const teamTunnel = { entrance: 0, half: 1.8, height: 2.7, service: false }
const serviceGate = { entrance: -16.5, half: 2.6, height: 3.4, service: true }

export function undercroft(build) {
  for (const gate of [teamTunnel, serviceGate]) {
    build.within({ at: [gate.entrance, 0, 0] }, () => passage(build, gate))
  }
  room(build, -7, 8, 3.4, teamTunnel)
  room(build, -25, -7, 4.5, serviceGate)
  partition(build)
  lockerRoom(build)
  utility(build)
}

function room(build, left, right, height, { entrance, half, height: clearance, service }) {
  const width = right - left
  const finest = 0.25
  build.surface("concrete", { from: [left, 0, -9], across: [width, 0, 0], up: [0, 0, -13], finest })
  build.surface("concrete_dark", { from: [left, height, -22], across: [width, 0, 0], up: [0, 0, 13], finest })
  const up = [0, height, 0]
  build.surface("concrete_dark", { from: [left, 0, -22], across: [width, 0, 0], up, finest })
  build.surface("tile", { from: [right, 0, -9], across: [-width, 0, 0], up, finest,
    holes: [[right - entrance - half, 0, half * 2, clearance]] })
  build.surface("concrete_dark", { from: service ? [left, 0, -9] : [right, 0, -22],
    across: [0, 0, service ? -13 : 13], up, finest })
}

function partition(build) {
  build.surface("steel", { from: [-7, 0, -9], across: [0, 0, -13], up: [0, 4.5, 0],
    holes: [[1.4, 0, 2.4, 2.5]], finest: 0.25, bothSides: true })
  for (const [turn, zone, title] of [[-90, "service_door", "UTILITY"], [90, "locker_room_door", "LOCKER ROOM"]]) {
    build.within({ at: [-7, 0, -11.6], turn }, () => {
      frame(build, zone, title, 1.2, 2.5, turn === -90)
      build.light([0, 2.8, 1], { reach: 4 })
    })
  }
}

function frame(build, zone, title, half, height, service) {
  const accent = service ? "warning" : "paint"
  const width = half * 2 + 0.6
  const finest = 0.125
  build.zone(zone, () => {
    for (const x of [-half - 0.3, half]) {
      build.surface(service ? hazard : accent, { from: [x, 0, 0.05], across: [0.3, 0, 0],
        up: [0, height, 0], finest, shade: 3 })
      build.line("lamp", [[x + 0.15, 0, 0.08], [x + 0.15, height, 0.08]], { normal: [0, 0, 1] })
    }
    build.surface("signboard", { from: [-width / 2, height, 0.05], across: [width, 0, 0], up: [0, 0.62, 0], finest })
    build.text("lettering", title, { at: [0, height + 0.08, 0.09], align: "center", size: half < 1.5 ? 0.39 : 0.51, shade: 3 })
    build.line(accent, [[-width / 2, height + 0.61, 0.08], [width / 2, height + 0.61, 0.08]], { shade: 4, finest })
    build.surface(accent, { from: [-half, 0.02, 0.09], across: [2 * half, 0, 0], up: [0, 0, -0.09], finest })
  })
}

const hazard = (x, y) => Math.floor((x + y) * 3) % 2 ? "warning" : "signboard"

function passage(build, { half, height, service }) {
  const finest = 0.25
  const width = 2 * half
  const accent = service ? "warning" : "paint"
  build.within({ at: [0, 0, -0.1] }, () =>
    frame(build, service ? "service_gate" : "tunnel", service ? "SERVICE  01" : "HOME TEAM", half, height, service))
  const exit = service ? -5.8 : -6.9
  build.text(service ? "warning" : "lettering_accent", service ? "UTILITY" : "LOCKER ROOM", {
    at: [0, height - 0.54, exit], size: 0.46, align: "center", shade: 3
  })
  build.within({ at: [0, 0, exit], turn: 180 }, () =>
    frame(build, service ? "utility_exit" : "locker_room_exit", "FIELD", half - 0.3, height - 0.62, service))
  build.surface("track", { from: [-half, 0, 0], across: [width, 0, 0], up: [0, 0, -9], finest })
  build.box({ top: "steel", bottom: "concrete_dark", rest: "steel" }, {
    from: [-half - 0.4, height, -9], size: [width + 0.8, 0.28, 8.9],
    faces: ["bottom", "top", "left", "right", "front"], finest })
  build.box("steel", { from: [-half - 0.4, height + 0.28, -0.45], size: [width + 0.8, 0.36, 0.35], finest })
  for (const side of [-1, 1]) {
    const x = side * half
    build.box(service ? "concrete_dark" : "tile", { from: [side < 0 ? x - 0.4 : x, 0, -9],
      size: [0.4, height, 8.9], faces: ["left", "right", "front"], finest })
    build.surface(accent, { from: [x * 0.76 - 0.1, 0.025, 0], across: [0.2, 0, 0], up: [0, 0, -9], finest: 0.125 })
    build.within({ at: [x, 0, -4.5], turn: side * 90 }, () => {
      build.surface(service ? hazard : "paint", { from: [-4.4, 0.6, 0.03], across: [8.9, 0, 0], up: [0, 0.3, 0], finest: 0.125, shade: 2.5 })
      build.sign("lettering", service ? "KEEP CLEAR" : "ONE TEAM", { at: [side * (service ? 1.6 : 1), 1.2, 0.06], height: service ? 0.59 : 0.72 })
    })
  }
  for (const z of [-1, -4.5, -8]) {
    build.surface("lamp", { from: [-0.8, height - 0.06, z - 0.11], across: [1.6, 0, 0], up: [0, 0, 0.22], finest: 0.125 })
    build.light([0, height - 0.35, z], { reach: 4.4, power: service ? 0.7 : 1.1 })
  }
}
