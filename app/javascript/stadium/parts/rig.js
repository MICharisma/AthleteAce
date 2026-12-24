import { EDGE, ring, ROOF, TOWER } from "stadium/layout"

export function rig(build) {
  for (const side of [-1, 1]) {
    for (const end of [-1, 1]) {
      // Keep the entire mast beyond the rounded corners of the canopy.
      const x = TOWER.x * side, z = TOWER.z * end
      build.within({ at: [x, 0, z], turn: Math.atan2(x, -z) * 180 / Math.PI }, tower)
    }
    const lip = EDGE.x + ROOF.out[0]
    // Offset the boards to clear the booth mullions and the raised hand in Section 112.
    const board = () => build.within({ at: [side * (lip - 4), ROOF.height - 7, side > 0 ? 15 : 8], turn: side * 90 }, scoreboard)
    side > 0 ? build.zone("scoreboard", board) : board()
  }
  for (let i = 0; i < 32; i++) {
    if ([4, 8, 9, 10, 12, 20, 23, 24, 28].includes(i)) continue

    const t = i / 32
    const at = ring(t, ROOF.out[0], ROOF.height)
    const next = ring(t + 0.001, ROOF.out[0])
    const turn = Math.atan2(next[2] - at[2], next[0] - at[0]) * 180 / Math.PI
    build.within({ at, turn }, pennant)
  }
}

function tower(build) {
  const corners = [[-2, -2], [2, -2], [2, 2], [-2, 2]]
  for (let i = 0; i < 4; i++) {
    const [x, z] = corners[i], [a, b] = corners[(i + 1) % 4]
    build.line("rail", [[x, 0, z], [x, 48, z]], { coarsest: 1 })
    for (let y = 0; y < 48; y += 6) {
      build.line("strut", [[x, y, z], [a, y + 6, b], [x, y + 6, z], [a, y, b]], { coarsest: 1 })
    }
  }
  for (const side of [-1, 1]) {
    build.line("rail", [[2 * side, 46, 2], [9 * side, 51, 2], [2 * side, 48, 2]])
  }
  build.within({ at: [0, TOWER.lamps, 2] }, lamps)
}

function lamps(build) {
  const face = (x, y) => [x, y, y * 0.48]
  build.surface("signboard", {
    from: face(-10, -4), across: [20, 0, 0], up: [0, 8, 3.84], finest: 1, bothSides: true
  })
  build.line("rail", [face(-10, -4), face(10, -4), face(10, 4), face(-10, 4)], { closed: true, coarsest: 1 })
  for (let row = -2; row <= 2; row++) {
    for (let column = -7; column <= 7; column++) {
      const [x, y, z] = face(column * 1.29, row * 1.52)
      build.node("lamp", [x, y, z + 0.2], { size: 2.4 })
    }
  }
  for (let i = 0; i < 380; i++) {
    // Start below the lamps, so the shafts don't speckle them.
    const depth = 16 + build.random() * 67
    const x = (build.random() - 0.5) * (18 + depth * 0.45)
    const y = (build.random() - 0.5) * (6 + depth * 0.2) - depth * 0.7
    build.node("beam", [x, y, depth + 2], { size: 1.25, shade: 0.8 * (1 - depth / 83) })
  }
}

function scoreboard(build) {
  for (const x of [-13, 13]) {
    build.line("rail", [[x, 7, -4], [x, 6, -0.5], [x, -6, -1.2], [x, 5, -4]], { coarsest: 0.75 })
  }
  build.box("signboard", { from: [-16, -7, -1], size: [32, 13, 1], finest: 1, shade: 0.3 })
  build.line("rail", [[-16, -7, 0], [16, -7, 0], [16, 6, 0], [-16, 6, 0]], { closed: true, coarsest: 0.75 })
  const label = (material, string, x, y, size) =>
    build.text(material, string, { at: [x, y, 0.35], size, align: "center", shade: 2 })
  label("lettering", "HOME", -11, -1.4, 3.35)
  label("lettering", "AWAY", 11, -1.4, 3.35)
  label("lettering_accent", "0 : 0", 0, -2.1, 4.2)
  label("neon", "00:00", 0, 2.9, 2.55)
  label("lettering", "WELCOME, ACE", 0, -6.4, 2.5)
  build.line("strut", [[-16, -3.15, 0], [16, -3.15, 0]], { coarsest: 0.5 })
  for (const side of [-1, 1]) {
    build.line("neon", [[side * 5, 4, 0], [side * 15, 4, 0]], { coarsest: 0.5 })
  }
}

function pennant(build) {
  build.line("rail", [[0, 0, 0], [0, 5, 0]], { coarsest: 0.5 })
  build.patch("flag", {
    width: 3.6, height: 1.9, finest: 0.5, coarsest: 0.5, shade: 2, bothSides: true, hull: false,
    shape: (u, v) => [3.6 * u, 4 + (v - 0.5) * (2 - u) - 0.4 * u, 0.45 * Math.sin(u * 5)]
  })
}
