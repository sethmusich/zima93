# Zima 93

A 3D psychological horror RPG and sandbox set in a small, fog-bound Moscow and the country around it, December 1993.

## Play

Made for desktop. Double-click `index.html`. It runs in Chrome, Edge, Firefox or Safari and works offline.
You are a cab driver and a veteran of the Soviet war in Afghanistan. You start at a table in a diner in Ustye, a fishing village outside the city, with your cab parked at the door. It is a sandbox for now: no missions, everything open. Progress saves by itself in that browser.

There is also a desktop version, see below.

| Key | On foot | In a car |
| --- | --- | --- |
| WASD | Move | Drive and steer |
| Left, right arrows | Turn the camera (it also follows you) | Turn the camera |
| Click | Start a fight with whoever is in reach | |
| Shift | Run (hold, uses energy) | |
| Space | Also runs | Handbrake |
| X | Switch between walking and jogging | |
| E | Talk, open, pick up, get in | Get out |
| Q, F, G | Eat, flashlight, throw a bottle | |
| H | | Horn |
| B, C, M, J, Esc | Bag, clothes, map, journal, menu | Same |

The cold ones notice you from further away when your flashlight is on. Gamepads work too.

## The country

The city sits in a country of about 2 by 2 km: hills, forest, a frozen river, five towns and six smaller places. Roads leave the city to the north, west and east, and a track crosses the ice to the south. A ring road joins the towns.

On the map (M), scroll to zoom, drag to move and click to set a marker. Hollow squares are towns you have not reached yet.

## Fights

Fights are turn-based and happen where you stand. Each turn you can walk, take one action and take one quick action, in any order. Click the ground to walk and an enemy to attack, press the number keys for the other moves, and Space to end your turn. Left and right arrows turn the camera.

- Jump them before they notice you and they lose their first turn.
- Walking away from someone next to you costs you a hit. Shove them first.
- The boxes at the top show everyone in turn order, with the current one lit up. Click an enemy's box to act on them.
- Health comes back slowly by itself outside fights, in about two minutes from empty. Sitting down or eating is faster.
- Guns: get into any car once and you find a Makarov with 12 rounds. The clothes stall sells a TT, a sawn-off shotgun and ammunition. Shooting wakes up everyone in the fight.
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
- Where a new game starts: `opening` in `js/19-main.js`. The place of the diner and the cab is `DINER` in `js/04-city.js`, its outside is in the `fish` list in `js/22-country.js`
- Things to pick up, clothes, armour, street talk, doors, loot, settings: `js/18-sandbox.js`
- The country: town positions (`SITES`), roads (`ROADL`), the river and the hills are in `js/02-land.js`. What stands in each town is the `PLACE` list in `js/22-country.js`, with the trees, country traffic and enemies
- The map: `js/17-map.js`
- People: bodies and animation are in `js/06-people.js`, winter hats, scarves, gloves and the three coat cuts (wool, quilted, sheepskin) in `js/06-wear.js`. What each person on the street looks like is the `LOOKS` table in `js/18-sandbox.js`
- Cars, traffic and taxi work: `js/16-cars.js`
- City layout and interiors: `js/04-city.js`, and the home yard in `js/03-district.js`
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
- Fonts: Stalinist One and PT Sans Narrow, SIL Open Font License 1.1
