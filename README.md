# Zima 93

A 3D psychological horror RPG and sandbox set in a small, fog-bound Moscow, December 1993.

## Play

Made for desktop. Double-click `index.html`. It runs in Chrome, Edge, Firefox or Safari and works offline.
You wake up in a diner with no memory and five things to find before you can leave. Progress saves by itself in that browser. The story has two endings, and the city stays open afterwards.

| Key | On foot | In a car |
| --- | --- | --- |
| WASD | Move | Drive and steer |
| Mouse, wheel | Look, zoom | Look, zoom |
| Left click, right click | Hit, throw | |
| Space | Dodge | Handbrake |
| Shift | Jog (tap twice and hold to run) | |
| X | Keep jogging, or go back to walking | |
| E | Talk, open, pick up, get in | Get out |
| Q, F, G | Eat, flashlight, throw a bottle | |
| H | | Horn |
| B, C, M, J, Esc | Bag, clothes, map, journal, menu | Same |

The cold ones notice you from further away when your flashlight is on. Gamepads work too.

The PS2 picture (low resolution, ghosting, glow, dithering, scanlines) can be changed or switched off under Settings. It lives at the end of `js/17-view.js`.

## What is in the folder

- `index.html`: page, menus and styling
- `js/01` to `js/19`: the game, one file per part, loaded in order by `js/boot.js`
- `assets/`: characters, dog, motion capture and fonts
- `js/three.min.js`: the three.js 3D library 0.160.0

## Where to change things

- Story and dialogue: `js/12-story.js`
- Things to pick up, the diner opening, clothes, armour, street talk, doors, loot, map, settings: `js/18-sandbox.js`
- Cars, traffic and taxi work: `js/16-cars.js`
- City layout and interiors: `js/04-city.js`, and the home yard in `js/03-district.js`
- Enemies and combat: `js/10-combat.js`
- Fog, light and the red world: `mood` in `js/15-sim.js`
- Music and sound, all generated in code: `js/09-sound.js`

## Credits

- Characters, dog and motion capture: Microsoft Rocketbox Avatar Library, MIT licence, see `assets/ROCKETBOX-LICENSE.md`. The faceless versions and outfits are modified from it.
- three.js: MIT licence, see `js/three-LICENSE.txt`
- Fonts: Stalinist One and PT Sans Narrow, SIL Open Font License 1.1
