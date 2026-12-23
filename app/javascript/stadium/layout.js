import { clamp } from "signal_chain_link/math"

// The stadium's shape in metres. The field lies on y = 0 around the origin,
// with its long side along x. The main stand is to the north (-z).
//
// Distances into the stands are measured `out` from the wall at the edge of
// the playing surface:
//
//   lower deck   out 0 to 20,  rising from y 1.2 to 9.5 in 25 rows
//   concourse    out 20 to 30, floor at y 9.5 and ceiling at y 13.5
//   upper deck   out 19 to 40, rising from y 14 to 27 in 24 rows
//   roof         out 27 to 44, at about y 34
export const FIELD = { length: 105, width: 68 }
export const EDGE = { x: 60.5, z: 42, corner: 22 }
export const LOWER = { out: [0, 20], rise: [1.2, 9.5], rows: 25 }
export const CONCOURSE = { out: [20, 30], floor: 9.5, ceiling: 13.5 }
export const UPPER = { out: [19, 40], rise: [14, 27], rows: 24 }
export const ROOF = { out: [27, 44], height: 34 }

// A floodlight tower stands past each corner, with its lamps at this height.
export const TOWER = { x: 73, z: 86, lamps: 55 }

// Gaps the bowl leaves for the rooms and stalls that other parts build. `x`
// and `z` are ranges along that side of the ground.
export const OPENINGS = {
  tunnel: { side: "north", x: [-20.2, -15.8], out: [0, 5.2] },
  service: { side: "north", x: [-37.5, -31.5], out: [0, 8] },
  booth: { side: "north", x: [-7.5, 7.5], out: [19, 27] },
  concessions: { side: "north", x: [14, 38], out: [30, 30] },
  boxOffice: { side: "east", z: [-12, 12], out: [30, 30] },
  seats: { side: "south", x: [-9, 9], out: [2.4, 16.8] }
}

const straightX = EDGE.x - EDGE.corner, straightZ = EDGE.z - EDGE.corner

export const around = out => 4 * (straightX + straightZ) + 2 * Math.PI * (EDGE.corner + out)

// A point on the ring that runs around the ground, `out` metres from the
// field-side wall. `t` goes from 0 to 1, starting at the middle of the north
// side and running east, south and west. Every ring has its corners at the
// same `t`, so rings at different depths line up.
export function ring(t, out = 0, y = 0) {
  const arc = Math.PI / 2 * EDGE.corner, corner = EDGE.corner + out
  const total = around(0)
  let along = ((t % 1) + 1) % 1 * total
  const straight = (span, from, to) => {
    if (along > span) { along -= span; return null }
    const by = along / span
    return [from[0] + (to[0] - from[0]) * by, y, from[1] + (to[1] - from[1]) * by]
  }
  const bend = (cx, cz, start) => {
    if (along > arc) { along -= arc; return null }
    const angle = start + along / EDGE.corner
    return [cx + corner * Math.sin(angle), y, cz - corner * Math.cos(angle)]
  }
  const [x, z, sx, sz] = [EDGE.x + out, EDGE.z + out, straightX, straightZ]
  return straight(sx, [0, -z], [sx, -z]) || bend(sx, -sz, 0) ||
    straight(2 * sz, [x, -sz], [x, sz]) || bend(sx, sz, Math.PI / 2) ||
    straight(2 * sx, [sx, z], [-sx, z]) || bend(-sx, sz, Math.PI) ||
    straight(2 * sz, [-x, sz], [-x, -sz]) || bend(-sx, -sz, 1.5 * Math.PI) ||
    [-sx * clamp(1 - along / sx, 0, 1), y, -z]
}

export const slope = ({ out, rise }, at) => rise[0] + (rise[1] - rise[0]) * (at - out[0]) / (out[1] - out[0])
