# The stadium scene

The signed-in homepage is a stadium an ace can look around in. Outside production, `/design/stadium` shows the same scene without signing in. It is built on a small framework in `app/javascript/scene/` that keeps three things apart:

| Piece | Decides | File |
| --- | --- | --- |
| **Structure** | where things are, and which *material* each surface is | `scene/structure.js` |
| **Skin** | what each material looks like: characters, pixels or pictures | `scene/skin.js` |
| **Stage** | camera, movement, tappable zones and drawing (WebGL2) | `scene/stage.js` |

A structure is made of *nodes*: small marks anchored in 3D space. Structures never mention characters or colours, so a new skin redraws the whole stadium without touching its geometry.

Marks keep a steady size on screen. Each surface is covered with nodes in several sizes, each half the last, and the stage draws whichever size suits the distance. Only surfaces near a place where the viewer stands get the smallest sizes.

## Add a skin

Copy `stadium/skins/ascii.js`, give every material a look, and add it to `stadium/skins.js` and to `StadiumScene::SKINS`. A mark is a character, `{ image: url }`, or a function that draws on a canvas tile. Settings are listed at the top of `scene/skin.js`.

## Add or change a part

A part is a function in `stadium/parts/` that receives a `Structure`. Units are metres, y is up, and angles are degrees. `stadium/stadium.js` places each part: `at` becomes its origin and `turn` spins it, so inside a part `-z` is always "ahead" and `+x` is to the right.

```js
export function kiosk(build) {
  build.light([0, 3.5, 2], { power: 0.8, reach: 9 })
  build.surface("tile", { from: [-3, 0, 4], across: [6, 0, 0], up: [0, 0, -4] })  // floor
  build.surface("concrete", { from: [-3, 0, 0], across: [6, 0, 0], up: [0, 3, 0], holes: [[2, 1, 2, 1.4]] })
  build.box({ top: "wood", rest: "steel" }, { from: [-2, 0, 0], size: [4, 1, 0.6] })
  build.text("lettering", "Pretzel ...... $4", { at: [-2, 2.4, 0.05], size: 0.16 })
  build.zone("kiosk", () => build.sign("neon", "SNACKS", { at: [0, 2.6, 0.05], height: 0.6 }))
}
```

| Method | Makes |
| --- | --- |
| `surface(material, { from, across, up, holes })` | a flat panel. Facing it, `across` runs right and `up` runs up. Floors run `up` away from you (`-z`); ceilings run it toward you (`+z`). It shows marks on its face only |
| `patch(material, { shape, width, height })` | a curved surface from `shape(u, v)` |
| `box(material, { from, size, faces })` | a box from its smallest corner. `material` can name each face |
| `column(material, { at, radius, top, height })` | an upright cylinder or cone |
| `line(material, points, { closed })` | rails, cables, frames and painted lines |
| `sign(material, string, { at, height, across })` | block lettering built from nodes |
| `text(material, string, { at, size, across })` | small print, one character per node |
| `node(material, at, { size, shade })` | one mark that faces the viewer: a person, a ball, a bulb |
| `within({ at, turn }, build)` | a nested frame |
| `zone(name, build)` | a tappable, glowing group of everything built inside |
| `light(at, { power, reach })` | a lamp for this part |

`material` and `shade` can be functions of the position in metres on a surface. `finest` and `coarsest` bound the node sizes (powers of two; `finest` defaults to 1/16 m). Use a larger `finest` where nobody stands close: halving it can quadruple the node count. `build.random()` repeats exactly on every visit.

## Add a place

Add it to `places` in `stadium/stadium.js` with `stand` (eye position), `look` ([yaw, pitch] on arrival), `path` (points leading in from above the field) and `exits`, which names the zone that glows for each place reachable from there. Then add its label to `config/locales/stadium_scene.en.yml` and its icon to `StadiumScene::PLACES`.
