import { Skin } from "signal_chain_link/skin"

// The floodlit terminal look: lime turf, steel-blue stands and cream paint.
export const ascii = new Skin({
  aspect: 0.6,
  font: '600 {size}px "JetBrains Mono", Menlo, monospace',
  base: { hull: "#0d1218", grain: 0.4 },
  materials: {
    turf: { marks: ".,:;i\"", colours: ["#b9e62e", "#9fce25", "#d4ff3a"], hull: "#0f1a0c", lean: 0.85, grain: 0.7 },
    turf_dark: { marks: "..,:;i", colours: ["#6f9a1c", "#86b321", "#5f8718"], hull: "#0b1409", lean: 0.85, grain: 0.7 },
    chalk: { marks: "-=", spot: "@", strokes: "=/|\\", colours: ["#ffffe4"], hull: "#2a2c26", glow: 0.12 },
    track: { marks: ".:-", colours: ["#597d88", "#4b6a74"], hull: "#0d1317", lean: 0.7 },
    concrete: { marks: ".:-=+", colours: ["#597d88", "#4f717c", "#668b96"], hull: "#10171c" },
    concrete_dark: { marks: " .:-", colours: ["#3f5963", "#35505a"], hull: "#0a0f13" },
    seat: { marks: ".:nuh#", colours: ["#4f7f8d", "#70afbc", "#5c93a1"], hull: "#0c1418", lean: 0.9 },
    seat_accent: { marks: ".:nuh#", colours: ["#a9d629", "#8bb522"], hull: "#10170b", lean: 0.9 },
    fan: { marks: "'!iloO0@", colours: ["#abebf6", "#70afbc", "#ffffe4"], hull: "#0c1418", lean: 1, grain: 1, lively: 0.5 },
    fan_accent: { marks: "!iloO0@", colours: ["#d4ff3a", "#ff5a36", "#ffffe4"], hull: "#0c1418", lean: 1, grain: 1, lively: 0.7 },
    steel: { marks: ".:=+#%", spot: "O", colours: ["#70afbc", "#8ccbd7", "#5f97a4"], hull: "#121b21" },
    strut: { marks: "-=#", strokes: "=/|\\", colours: ["#70afbc", "#8ccbd7"] },
    rail: { marks: "-=", spot: "=", strokes: "=/|\\", colours: ["#abebf6"], glow: 0.08 },
    glass: { marks: "   .'/", colours: ["#8aebff"], hull: "#0d1c22" },
    wood: { marks: ".:~=≈#", spot: "O", colours: ["#b98554", "#a06f43", "#cf9a66"], hull: "#17110b" },
    tile: { marks: ".:+#", colours: ["#7d9aa3", "#92b0b9"], hull: "#11181c", grain: 0.2 },
    carpet: { marks: ".:;%", colours: ["#5c7f1a", "#74a01f"], hull: "#0d1408", grain: 0.6 },
    cloth: { marks: ".:;%&", colours: ["#ffffe4", "#dfe3d0"], hull: "#1c1d19" },
    jersey: { marks: ":;%&#", colours: ["#d4ff3a", "#b9e62e"], hull: "#1a2208" },
    paint: { marks: ".:-=#", colours: ["#d4ff3a"], hull: "#161f08" },
    signboard: { marks: " ..:", colours: ["#3f5963"], hull: "#0a0d11", grain: 0.2 },
    lettering: { marks: "+*#@", colours: ["#ffffe4"], hull: "#0a0d11", glow: 0.35, grain: 0.3 },
    lettering_accent: { marks: "+*#@", spot: "O", colours: ["#d4ff3a"], hull: "#0a0d11", glow: 0.45, grain: 0.3 },
    neon: { marks: "=*#@", spot: "O", colours: ["#ff5a36", "#ff7a5a"], hull: "#1f0d08", glow: 0.8, grain: 0.3 },
    lamp: { marks: "*O0@", spot: "O", colours: ["#ffffe4", "#f4ffd0"], hull: "#3b3c30", glow: 1 },
    screen: { marks: ".:-=+*", spot: "O", colours: ["#8aebff", "#5fd0e6"], hull: "#0b2630", glow: 0.5, grain: 0.8, lively: 1.5 },
    pipe: { marks: "-=#", strokes: "=/|\\", colours: ["#ff8a5c", "#d96b3f"], hull: "#1c100a" },
    warning: { marks: "/=#", spot: "O", colours: ["#f5b041", "#ffd27a"], hull: "#1f1608", grain: 0.2 },
    food: { marks: "oO0@&", colours: ["#f5b041", "#ff8a5c", "#ffffe4"], hull: "#1c1409" },
    paper: { marks: ".:-=", spot: "O", colours: ["#ffffe4", "#e6e2c4"], hull: "#22221c" },
    star: { marks: ".:+*", colours: ["#abebf6", "#597d88", "#ffffe4"], grain: 1, lively: 0.25 },
    skyline: { marks: " .:n|", spot: "=", colours: ["#2e444d", "#3f5963", "#f5b041"], hull: "#080b0f", grain: 1 },
    beam: { marks: " .':", colours: ["#8aebff", "#ffffe4"], lean: 1, grain: 1 },
    flag: { marks: ">=#", colours: ["#ff5a36", "#d4ff3a"], hull: "#1f0d08", lively: 2 }
  }
})
