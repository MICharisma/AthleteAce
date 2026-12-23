import { bars, squareSkin } from "stadium/skins/square"

// Snap edges to a 16 by 16 grid, even for the smallest LEDs.
function square(side) {
  return (context, width) => {
    const size = width * side / 16
    const edge = (width - size) / 2
    context.fillRect(edge, edge, size, size)
  }
}

const squares = Array.from({ length: 17 }, (_, side) => square(side))
const ramp = (...sides) => sides.map(side => squares[side])
const panel = ramp(4, 6, 8, 10, 12, 14)
const solid = ramp(12, 14, 16)
const lights = ramp(2, 4, 6, 8, 10, 12)
const sparse = ramp(0, 0, 2, 4, 6)
const crowd = ramp(4, 6, 8, 12)
const heavy = bars(0.32)

export const pixels = squareSkin({
  turf: { marks: panel, hull: "#334e15", colours: ["#9ac929", "#a9da31", "#96c324"], grain: 0.28 },
  turf_dark: { marks: panel, hull: "#203911", grain: 0.28 },
  chalk: { marks: solid, strokes: heavy },
  track: { marks: panel, hull: "#1d303a" },
  concrete: { marks: panel, hull: "#21333e" },
  concrete_dark: { marks: panel, hull: "#101d27" },
  seat: { marks: panel, hull: "#142e3b" },
  seat_accent: { marks: panel, hull: "#35460e" },
  fan: { marks: crowd, lean: 1 },
  fan_accent: { marks: crowd, lean: 1 },
  steel: { marks: panel, hull: "#243f4e" },
  strut: { marks: solid, strokes: heavy },
  rail: { marks: solid },
  glass: { marks: sparse, hull: "#123645" },
  wood: { marks: panel, hull: "#432618" },
  tile: { marks: panel, hull: "#293c47" },
  carpet: { marks: panel, hull: "#24320e" },
  cloth: { marks: panel, hull: "#52564a", colours: ["#c4c8b6"] },
  jersey: { marks: panel, hull: "#405319", colours: ["#93bd1b", "#a3ce25"] },
  paint: { marks: solid, hull: "#405915" },
  signboard: { marks: [squares[0], squares[2]] },
  lettering: { marks: solid },
  lettering_accent: { marks: solid },
  neon: { marks: [squares[13]], strokes: heavy },
  lamp: { marks: solid, hull: "#696b50" },
  screen: { marks: lights, hull: "#0a2635", colours: ["#3288ab", "#43a9bc"], glow: 0.18 },
  pipe: { marks: solid, hull: "#512115", strokes: heavy },
  warning: { marks: solid, hull: "#543812" },
  food: { marks: crowd, hull: "#542d12" },
  paper: { marks: solid, hull: "#555347" },
  star: { marks: sparse },
  skyline: { marks: sparse, spot: squares[12] },
  beam: { marks: sparse, lean: 1 },
  flag: { marks: solid }
})
