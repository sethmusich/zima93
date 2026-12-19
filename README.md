# Nor’easter 93

A 3D psychological horror RPG and sandbox set in Monmouth, Maine, the lakes and back roads around it, December 1993.

## Play

Made for desktop. Double-click `index.html`. It runs in Chrome, Edge, Firefox or Safari and works offline.
You come to in a booth at Leone’s on Main Street, halfway through a hot dog, with no idea who you are or how you got there. It is a sandbox for now: no missions, everything open. Progress saves by itself in that browser.

There is also a desktop version, see below.

| Key | On foot | In a car |
| --- | --- | --- |
| WASD | Move | Drive and steer |
| Left, right arrows | Turn the camera (it also follows you) | Turn the camera |
| Click | Start a fight with whoever is in reach | |
| Shift | Run (hold, uses energy) | |
| Space | | Handbrake |
| X | Switch between walking and jogging | |
| E | Talk, open, pick up, get in | Get out |
| Q, F, G | Eat, flashlight, throw a bottle | |
| H | | Horn |
| B, C, M, J, Esc | Bag, clothes, map, journal, menu | Same |

The cold ones notice you from further away when your flashlight is on. Gamepads work too.

## The town

Monmouth, about 2.3 by 2 km of it: Monmouth Center on Main Street (Cumston Hall, the Kwik Shop, the fire and police stations, Leone’s, the general store and the thrift shop), the Academy and the fairgrounds across from it, North Monmouth and the Tex Tech mill on Route 202, East Monmouth, and the frozen ponds: Cochnewagon, Wilson Pond and Annabessacook. You can walk out on the ice. Route 202 runs across the north; Main Street, Academy Road, Blaisdell, Berry, Maple, Sanborn, Annabessacook Road, Waugan Road, Wilson Pond Road and Beach Road join it all up.

On the map (M), scroll to zoom, drag to move and click to set a marker. Hollow squares are towns you have not reached yet.

## Fights

Fights are turn-based and happen where you stand. Each turn you can walk, take one action and take one quick action, in any order. Click the ground to walk and an enemy to attack, press the number keys for the other moves, and Space to end your turn. Left and right arrows turn the camera.

- Jump them before they notice you and they lose their first turn.
- Walking away from someone next to you costs you a hit. Shove them first.
- The boxes at the top show everyone in turn order, with the current one lit up. Click an enemy's box to act on them.
- Health comes back slowly by itself outside fights, in about two minutes from empty. Sitting down or eating is faster.
- Guns: get into any car once and you find a .38 revolver with 12 rounds. The thrift shop sells a deer rifle, a sawn-off shotgun and ammunition. Shooting wakes up everyone in the fight.
- People who are held, winding up or off balance do not turn round: get behind them.

The picture is clean and full resolution by default. The old PS2 look (low resolution, ghosting, dithering) is still under Settings, with scanlines and film grain as separate switches. Both live at the end of `js/17-view.js`. Surface materials are the `M` list near the top of `js/03-district.js`.

## Desktop app

The same game in its own window, with no browser around it. You need [Node.js](https://nodejs.org) to build it:

```
cd desktop
npm install
npm run mac        # or mac-intel, win, linux
```

The app appears in `desktop/out`. Only the version for Macs with Apple chips has been built and tested. It is not signed with an Apple developer account, so other Macs show a warning the first time it is opened. `npm start` runs it without packaging.

## What is in the folder

- `index.html`: page, menus and styling
- `js/01` to `js/22`: the game, one file per part, loaded in order by `js/boot.js`
- `desktop/`: the desktop app
- `assets/`: characters, dog, motion capture and fonts; scanned props (`models.js`, `skins*.js`) and photo surfaces (`tex*.js`); cars (`cars*.js`) and guns (`guns.js`)
- `tools/`: the fight balance test, and the converters that pack downloaded models for the game (`props.mjs` for props, `cars.mjs` for cars and guns)
- `js/three.min.js`: the three.js 3D library 0.160.0

## Where to change things

- Story: `js/12-story.js` is empty and ready for a new one. The notes at the top say how to add steps, conversations and scenes
- Where a new game starts: `opening` in `js/19-main.js`. Leone’s is `LEONES` in `js/04-city.js`, its inside is the `diner` room at the end of the same file
- Things to pick up, clothes, armour, street talk, doors, loot, settings: `js/18-sandbox.js`
- The country: town positions (`SITES`), roads (`ROADL`), the lakes and the hills are in `js/02-land.js`. What stands in town is in `js/04-city.js` (the `TOWN` list); `js/22-country.js` builds it tile by tile, with the trees, traffic and enemies
- The map: `js/17-map.js`
- People: bodies and animation are in `js/06-people.js`, winter hats, scarves, gloves and the three coat cuts (wool, quilted, sheepskin) in `js/06-wear.js`. What each person on the street looks like is the `LOOKS` table in `js/18-sandbox.js`
- Cars and traffic: `js/16-cars.js`
- Town buildings and interiors: `js/04-city.js`
- Buildings: the kit of windows, balconies, doors, cornices, roofs and fences is `js/02-build.js`
- Props: `scanAt('drum', x, z, turn, scale, height)` places a scanned model, `scanM('drum')` makes one that can move. The names are in the list in `tools/props.mjs`; add a Poly Haven model there and run it again to get more
- Fights: rules and balance in `js/20-rules.js`, what you see in `js/21-battle.js`. `node tools/fights.js` plays thousands of fights to check the balance
- Enemies and loot: `js/10-combat.js`
- Fog, light and the red world: `mood` in `js/15-sim.js`
- Music and sound, all generated in code: `js/09-sound.js`

## Credits

- Characters, dog and motion capture: Microsoft Rocketbox Avatar Library, MIT licence, see `assets/ROCKETBOX-LICENSE.md`. The faceless versions and outfits are modified from it.
- Props and surface photos: [Poly Haven](https://polyhaven.com), CC0 (no credit required, given gladly)
- Cars and guns: 13 models from Sketchfab, CC BY 4.0. The authors must be credited: see `assets/CARS-CREDITS.md`, also shown under Settings in the game
- three.js: MIT licence, see `js/three-LICENSE.txt`
- Fonts: Alfa Slab One and PT Sans Narrow, SIL Open Font License 1.1
