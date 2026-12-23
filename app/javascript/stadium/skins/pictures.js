import { bars, squareSkin } from "stadium/skins/square"

// Draw in a 16-unit square. A single white silhouette takes the scene's tint.
function sticker(...layers) {
  return (context, width) => {
    context.scale(width / 16, width / 16)
    for (const [path, colour = "#fff"] of layers) {
      context.fillStyle = colour
      context.fill(new Path2D(path))
    }
  }
}

const cut = path => sticker([path])
const dot = cut("M8 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6")
const disc = cut("M8 1a7 7 0 1 0 0 14a7 7 0 1 0 0-14")
const glint = cut("M8 0L10 6 16 8 10 10 8 16 6 10 0 8 6 6Z")
const star = cut("M8 0L10 5 16 6 12 10 13 16 8 13 3 16 4 10 0 6 6 5Z")
const blank = () => {}
const sprig = cut("M5 14L2 7 7 10 12 4 10 14Z")
const tuft = cut("M4 14L0 5 6 9 7 1 10 9 16 4 12 14Z")
const grass = [sprig, tuft, cut("M3 14L0 3 5 8 8 0 10 8 16 2 13 14Z")]
const seat = cut("M2 3Q2 1 4 1H12Q14 1 14 3L13 9H3ZM1 10H15V13H13V16H10V13H6V16H3V13H1Z")
const folded = cut("M3 3H13V12H12V15H10V12H6V15H4V12H3Z")
const brick = cut("M1 1H15V7H1ZM0 9H7V15H0ZM9 9H16V15H9Z")
const joint = cut("M1 3H15V6H1ZM0 10H7V13H0ZM9 10H16V13H9Z")
const rivet = cut("M5 2H11L15 8 11 14H5L1 8ZM5 8L8 11 11 8 8 5Z")
const plank = cut("M0 1H16V6H6L2 4H0ZM0 8H16V14H0L5 12H12L7 11H0Z")
const pane = cut("M1 10L10 1H14L1 14ZM6 15L15 6V10L10 15Z")
const weave = cut("M1 2L7 7V12L1 7ZM9 7L15 2V7L9 12Z")
const stripe = cut("M0 10L10 0H16L0 16ZM10 16L16 10V16Z")
const jersey = cut("M5 1L8 4 11 1 16 4 14 8 12 7V15H4V7L2 8 0 4ZM6 6V8H8V12H10V6Z")
const bulb = cut("M5 11C-1 6 3 0 8 0S17 6 11 11ZM5 12H11V15H5Z")
const ticket = cut("M0 3H16V6Q12 8 16 10V13H0V10Q4 8 0 6ZM9 5V11H11V5Z")
const flag = cut("M1 1H3Q6 0 9 2T16 2V10Q13 12 9 10T3 10V16H1Z")
const windowLight = cut("M3 3H7V8H3ZM9 3H13V8H9Z")
const meter = cut("M1 9H4V14H1ZM6 2H9V14H6ZM11 5H14V14H11Z")
const tread = cut("M2 1H6V9H2ZM10 7H14V15H10Z")
const tag = cut("M1 5Q1 1 5 1H11Q15 1 15 5V11Q15 15 11 15H5Q1 15 1 11Z")

function fan(shirt, face, cheering) {
  return sticker(
    [cheering ? "M5 9H11L14 4 16 5 13 12 12 15H4L3 12 0 5 2 4Z" : "M2 15Q2 8 8 8T14 15Z", shirt],
    ["M8 2a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7", face],
    ["M4 5Q4 0 8 0T12 3H14V5Z", shirt],
    ["M6 5H7V7H6ZM9 5H10V7H9Z", "#121b21"]
  )
}

const home = ["#65bccd", "#ffda99"]
const away = ["#abebf6", "#d58350"]
const lime = ["#c8f332", "#df905a"]
const coral = ["#ff6645", "#ffe2ac"]
const popcorn = sticker(
  ["M1 7L3 15H13L15 7Z", "#ff593c"],
  ["M4 7L5 15H7V7ZM9 7V15H11L12 7Z", "#fffde3"],
  ["M1 8Q-1 3 4 3Q7 -3 11 2Q17 2 15 8Z", "#ffdc76"],
  ["M5 5Q7 1 10 5L9 8H5Z", "#fffde3"]
)

export const pictures = squareSkin({
  turf: { marks: grass, hull: "#34520e", lean: 0.85, scale: 0.64 },
  turf_dark: { marks: grass, hull: "#21380c", lean: 0.85, scale: 0.64 },
  chalk: { marks: [disc], strokes: bars(0.29) },
  track: { marks: [tread] },
  concrete: { marks: [joint, joint, brick], hull: "#1b303a" },
  concrete_dark: { marks: [joint, brick], hull: "#0e1920" },
  seat: { marks: [folded, seat, seat], hull: "#1a3644" },
  seat_accent: { marks: [folded, seat, seat], hull: "#374710" },
  fan: { marks: [fan(...home, false), fan(...away, false), fan(...home, true), fan(...away, true)], tint: 0, lean: 1 },
  fan_accent: { marks: [fan(...lime, false), fan(...coral, false), fan(...lime, true), fan(...coral, true)], tint: 0, lean: 1 },
  steel: { marks: [dot, dot, rivet], spot: disc, hull: "#19323f" },
  strut: { marks: [rivet], strokes: bars(0.3) },
  rail: { marks: [disc] },
  glass: { marks: [blank, blank, blank, pane] },
  wood: { marks: [plank], spot: disc, hull: "#482d1c" },
  tile: { marks: [tag], hull: "#2f4850" },
  carpet: { marks: [weave], hull: "#273815" },
  cloth: { marks: [weave], hull: "#676b60", colours: ["#c4c8b6"] },
  jersey: { marks: [jersey], hull: "#455d15", colours: ["#95be1c", "#a1cb27"] },
  paint: { marks: [tag] },
  signboard: { marks: [blank, cut("M6 6H10V10H6Z")] },
  lettering: { marks: [disc] },
  lettering_accent: { marks: [disc] },
  neon: { marks: [disc], strokes: bars(0.27) },
  lamp: { marks: [bulb] },
  screen: { marks: [dot, pane, meter], spot: disc, hull: "#0a2635", colours: ["#3288ab", "#43a9bc"], glow: 0.18 },
  pipe: { marks: [dot, rivet], hull: "#572714", strokes: bars(0.32) },
  warning: { marks: [stripe], spot: disc },
  food: { marks: [popcorn], tint: 0, lean: 0.95 },
  paper: { marks: [ticket], spot: disc },
  star: { marks: [dot, dot, glint, star] },
  skyline: { marks: [blank, blank, windowLight], spot: windowLight },
  beam: { marks: [blank, blank, dot, glint], lean: 1 },
  flag: { marks: [flag] }
})
