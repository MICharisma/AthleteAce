import { TOWER } from "stadium/layout"
import { field } from "stadium/parts/field"
import { rig } from "stadium/parts/rig"
import { sky } from "stadium/parts/sky"
import { bowl } from "stadium/parts/bowl"
import { undercroft } from "stadium/parts/undercroft"
import { concessions } from "stadium/parts/concessions"
import { boxOffice } from "stadium/parts/box_office"
import { booth } from "stadium/parts/booth"
import { seats } from "stadium/parts/seats"

const floodlights = [[-1, -1], [1, -1], [-1, 1], [1, 1]]
  .map(([side, end]) => ({ at: [side * TOWER.x, TOWER.lamps, end * TOWER.z], power: 0.48, reach: 240 }))
const outdoors = { ambient: 0.1, lights: floodlights }

export const stadium = {
  lettering: '700 128px "Big Shoulders"',
  parts: [
    { name: "field", options: outdoors, build: field },
    { name: "bowl", options: outdoors, build: bowl },
    { name: "rig", options: { ambient: 0.45 }, build: rig },
    { name: "sky", options: { ambient: 0.7 }, build: sky },
    { name: "undercroft", options: { at: [-18, 0, -42], ambient: 0.16 }, build: undercroft },
    { name: "booth", options: { at: [0, 14.6, -61], ambient: 0.22 }, build: booth },
    { name: "concessions", options: { at: [26, 9.5, -72], ambient: 0.2 }, build: concessions },
    { name: "box_office", options: { at: [90.5, 9.5, 0], turn: 90, ambient: 0.2 }, build: boxOffice },
    { name: "seats", options: { ...outdoors, at: [0, 1.2, 42], turn: 180 }, build: seats }
  ],
  // `path` leads in from the open air above the field.
  places: {
    field: {
      stand: [0, 2.2, 6], look: [0, 9],
      exits: { locker_room: "tunnel", utility: "service_gate", booth: "booth", concessions: "concessions", box_office: "box_office", seats: "seats" },
      links: { play: "pitch", games: "dugout", leaders: "scoreboard" }
    },
    box_office: {
      stand: [84, 11.2, 0], look: [90, 2], path: [[66, 14, 0], [77, 11.6, 0]],
      exits: { field: "pitch", concessions: "concessions", booth: "booth", seats: "seats" },
      links: { quests: "window_1", wallet: "window_2", saved: "window_3", ratings: "window_4", shared_space: "ticket" }
    },
    locker_room: {
      stand: [-17, 1.7, -54], look: [0, 0], path: [[-18, 1.9, -36], [-18, 1.7, -46]],
      exits: { field: "locker_room_exit", utility: "service_door" },
      links: { profile: "own_locker", players: "lockers", playbooks: "tactics" }
    },
    seats: {
      stand: [0, 6.5, 52], look: [0, -2], path: [[0, 9, 38]],
      exits: { field: "pitch", booth: "booth", locker_room: "tunnel", utility: "service_gate", concessions: "concessions", box_office: "box_office" },
      links: { teams: "flag", leaders: "scoreboard" }
    },
    utility: {
      stand: [-34, 1.7, -53], look: [0, 0], path: [[-34.5, 2.2, -36], [-34.5, 1.9, -46]],
      exits: { field: "utility_exit", locker_room: "locker_room_door" },
      links: { settings: "breakers", moderate: "tools", admin: "boiler" }
    },
    concessions: {
      stand: [26, 11.2, -65.5], look: [0, 2], path: [[26, 14, -48], [26, 11.6, -60]],
      exits: { field: "pitch", seats: "seats", box_office: "box_office" },
      links: { browse: "menu" }
    },
    booth: {
      stand: [0, 16.4, -64], look: [180, -14], path: [[0, 17.5, -50]],
      exits: { field: "pitch", seats: "seats", box_office: "box_office" },
      links: { shout_out: "microphone", latest: "program", history: "preview" }
    }
  }
}
