# The stadium scene

The signed-in homepage is a stadium an ace can look around in. Outside production, `/design/stadium` shows the same scene without signing in.

It is built with [SignalChainLink](https://github.com/MICharisma/signal_chain_link), the gem that draws 3D scenes. Its README explains parts, places and skins. To change the gem and the stadium together, start the app with `SIGNAL_CHAIN_LINK_PATH` set to a checkout of it.

| What | Where |
| --- | --- |
| The stadium's parts and places | `app/javascript/stadium/` |
| Its three skins | `app/javascript/stadium/skins/` |
| The places and skins on offer, and their icons | `app/components/stadium_scene.rb` |
| Their names and the page's words | `config/locales/stadium_scene.en.yml` |
| AthleteAce's colours and type | `app/assets/tailwind/components/stadium_scene.css` |

`spec/javascript/stadium_test.mjs` checks that every exit leads somewhere and every skin covers every material.

## Add a skin

Copy `stadium/skins/ascii.js`, give every material a look, and add it to `stadium/skins.js`, `StadiumScene::SKINS` and the locale file.

## Add a place

Add it to `places` in `stadium/stadium.js`, then add its icon to `StadiumScene::PLACES` and its name to the locale file.
