import { Skin } from "signal_chain_link/skin"
import { ascii } from "stadium/skins/ascii"

// The shader turns each stroke through the remaining fraction of 45 degrees.
export function bars(thickness) {
  return [0, 1, 2, 3].map(step => (context, width, height) => {
    context.translate(width / 2, height / 2)
    context.rotate(-step * Math.PI / 4)
    context.fillRect(-width, -height * thickness / 2, width * 2, height * thickness)
  })
}

export function squareSkin(looks) {
  const strokes = bars(0.21)
  const materials = {}
  for (const name of ascii.names) {
    const { colours, glow, hull, grain, lively } = ascii.materials[name]
    materials[name] = { colours, glow, hull, grain, lively, strokes, ...looks[name] }
  }
  return new Skin({ aspect: 1, font: ascii.font, materials })
}
