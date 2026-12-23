import { heading, scale } from "signal_chain_link/math"

export function sky(build) {
  for (let i = 0; i < 1150; i++) {
    const yaw = build.random() * 360
    const elevation = Math.asin(build.random() ** 1.4) * 180 / Math.PI
    const distance = 280 + build.random() * 280
    const magnitude = build.random() ** 3
    build.node("star", scale(heading(yaw, elevation), distance), {
      size: distance * (0.006 + 0.012 * magnitude), shade: 0.3 + magnitude
    })
  }
  build.within({ at: scale(heading(-21, 32), 245), turn: -21 }, moon)
  skyline(build)
}

function moon(build) {
  // Cut a smaller offset disc out of the lit face, leaving a thin earthlit rim.
  const radius = 15
  for (let row = -8; row <= 8; row++) {
    const y = row * 1.8
    for (let x = -radius; x <= radius; x++) {
      const distance = Math.hypot(x, y)
      if (distance > radius) continue
      const dark = Math.hypot(x + 6, y - 3) < radius - 1
      if (dark && distance < radius - 1) continue
      const at = [x, y * 0.848, y * 0.53]
      build.node(dark ? "star" : "lettering", at, {
        size: 2.4, shade: dark ? 0.3 : 1.4
      })
    }
  }
}

function skyline(build) {
  for (let block = 0; block < 78; block++) {
    const yaw = block * 360 / 78
    const distance = 238 + build.random() * 68
    const floors = 9 + Math.floor(build.random() ** 2 * 19)
    const width = 10 + build.random() * 10
    build.within({ at: scale(heading(yaw, 0), distance), turn: yaw }, () => {
      building(build, width, floors)
    })
  }
}

function building(build, width, floors) {
  const height = floors * 4
  build.surface("skyline", {
    from: [-width / 2, 0, 0], across: [width, 0, 0], up: [0, height, 0],
    finest: 8, shade: 0.2
  })
  for (let floor = 4; floor < floors; floor++) {
    for (let x = 2; x < width - 1; x += 2.5) {
      if (build.random() < 0.63) continue
      build.node("skyline", [x - width / 2, floor * 4, 0.2], { size: 2.8, shade: 1.1 })
    }
  }
  if (floors > 23) {
    build.line("strut", [[0, height, 0], [0, height + 10, 0]], { finest: 2, shade: 0.5 })
    build.node("neon", [0, height + 10, 0], { size: 2.4 })
  }
}
