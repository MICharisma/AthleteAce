# The stadium scene

The signed-in homepage is a stadium an ace can look around in. Outside production, `/design/stadium` shows the same scene without signing in.

It is built with [SignalChainLink](https://github.com/MICharisma/signal_chain_link), the gem that draws 3D scenes. Its README explains parts, places and skins. To change the gem and the stadium together, start the app with `SIGNAL_CHAIN_LINK_PATH` set to a checkout of it.

| What | Where |
| --- | --- |
| The stadium's parts and places | `app/javascript/stadium/` |
| Its three skins | `app/javascript/stadium/skins/` |
| The places and skins on offer, and their icons | `app/components/stadium_scene.rb` |
| The pages each place links to | `StadiumScene#links` |
| Their names and the page's words | `config/locales/stadium_scene.en.yml` |
| AthleteAce's colours and type | `app/assets/tailwind/components/stadium_scene.css` |

`spec/javascript/stadium_test.mjs` checks that every exit leads somewhere, every link has something to light up, and every skin covers every material.

## Add a skin

Copy `stadium/skins/ascii.js`, give every material a look, and add it to `stadium/skins.js`, `StadiumScene::SKINS` and the locale file.

## Add a place

Add it to `places` in `stadium/stadium.js`, then add its icon to `StadiumScene::PLACES` and its name to the locale file.

## Add a link

A link is a real link under the place's name, and an object in the stadium that opens the same page. Add its path to `StadiumScene#links`, its words to `links` in the locale file, and the zone it lights to that place's `links` in `stadium/stadium.js`. If no part draws that zone yet, wrap the object in `zone` where the part draws it.
