# Romani ite domum

An offline settlement game for macOS. Choose one of five communities. Lead an island economy of 69 building types per people and 45 goods, watch carriers deliver each load and explore the coast.

## Play

Open `dist/Romani ite domum.app` in Finder. [Play Romani ite domum.command](Play%20Romani%20ite%20domum.command) opens the regular game. On a fresh checkout it can build the game. The game runs without the editor or additional game files. It uses Metal on macOS and includes both Apple silicon and Intel executables.

The project lives in `~/Projects/romani-ite-domum`. There is a separate `dist/Romani ite domum Preview.app`. The preview keeps its own saves in `~/Library/Application Support/Alderwake Preview/saves`. The earlier Alderwake profile names stay in place across upgrades. The regular game and the preview each have one fixed path.

1. Choose **New island**, pick a landscape and a people, then **Set sail**. Or follow the five letters of the **Campaign**.
2. Click a free point near trees and choose the woodcutters. Click the Hall's flag, press the road button and click the new building's flag. Add a sawmill, stonecutters and a forester the same way.
3. Raise a guardhouse at the edge of your land. The first guard to arrive claims the country around it.

The rules follow Settlers II. The Hall holds 46 guards, helpers and trained people and the usual opening stock. Goods wait at flags, eight at most, and one carrier walks each stretch of road. A road in heavy use widens and gets a donkey, later it is paved. Workers live where they work. A building that burns gives nothing back.

| People | From |
| --- | --- |
| Aurelia | Rome |
| Saffron League | West African Sahel |
| Fjord Clans | Norse, Viking age |
| Jade Rivers | China |
| Torc Kindred | Celts, Iron Age |

**Guided village** starts with a few working huts and a charter of seven goals. **Bare shore** starts with the Hall alone. In a **Harbour race** Gullhaven grows on an island just like yours, and guards of both Halls can settle the race in single combat. A chapter of the campaign ends once the old stone gate lies inside your border.

A day lasts seven and a half minutes.

## The screen

Four buttons lie at the bottom: map, main menu, building sites and messages. Everything else opens where you click. The main menu holds the shares of each good, the order of transport, tools, military, ships, inventory, statistics, production, productivity, buildings, the charter, research and the options.

- **Free point.** The buildings that fit there, by size, and a flag. Rest the pointer on one to see its price and its outline on the island. **R** turns the entrance.
- **Flag.** Build a road, open a waterway on the shore, send a geologist or a scout, or pull the flag down.
- **Road.** Set a flag on it or remove it. Once your scholar knows how, have it paved.
- **Building.** What it holds and how busy it was in the last minute. Stop its work, watch it from close by, or destroy it. Garrisons take coins or refuse them, a drill hall trains with sword or bow, an exchange sells what you have too much of.
- **Hall, storehouse, harbour.** Goods and people. Choose **Collect**, **Send away** or **Refuse**, then the goods or trades it applies to. A harbour prepares expeditions.
- **Academy.** Choose what the scholar studies. The campaign opens more and more to choose from.
- **Village.** Send gifts, trade, play or attack. **Treasure.** Send a carrier for the chest.

## Controls

| Action | Control |
| --- | --- |
| Move | Two-finger swipe, drag, WASD or arrows |
| Zoom | Pinch or wheel |
| Turn the island | Q or Shift + Q |
| Back to the Hall | H |
| Building sites | Space |
| Main menu, map, messages, inventory | M, L, N, I |
| Names, then how busy each house is | C |
| Pause | P |
| Turn the entrance of a new building | R or Shift + R |
| Lay a road | Click on. Right click or Backspace goes back a step, Escape gives up |
| Close a window | Its cross, a right click or Escape |
| Save | F2 or ⌘S |
| Hide the interface, full screen, options | F10, F11, F12 |
| Playtest controls | Type `winter`, then Option + 1 to 6 for the speed, F7 for the fog, F8 to open all research, and a click on a free coast to found a Hall |

The island saves itself every minute and when you leave. **Options → Save** has three places of your own. Files live under `~/Library/Application Support/Alderwake/saves`. Islands from before 23 December 2026 cannot be opened any more; their files are kept.

## Work on the game

Read [the living spec index](DOCS_INDEX.md) for the product, system design, decisions and relevant checks. The Godot project opens at [game/project.godot](game/project.godot).

For background work during a playtest, use `scripts/test` or `scripts/engine --headless` and review existing images in `logs/Menus` and `logs/Buildings`. To render new frames without disturbing anyone, start `QUIET=1 scripts/engine`: [a small library](scripts/quiet.m) keeps the Dock icon, the focus and the window away. The picture scripts below do this themselves; `scripts/profile` does not, because it measures a visible window. Append `--headless` to the package or preview command to test each exported game without taking screenshots. The `--sandbox` option isolates saves and preferences only.

| Command | Purpose |
| --- | --- |
| `scripts/setup` | Install the Godot 4.8 stable editor for this Mac and its universal export template in `.tools/godot-4.8`. Run once after upgrading from 4.5.1. The download is about 1.4 GB. |
| `scripts/test` | Rebuild artwork in a scratch directory with Node.js, import the game and run the headless suites with isolated saves. Set `ALDER_TEST_JOBS=4` to run four scenarios at once after import. |
| `scripts/check-resumes` | Compare actual 1440 × 900 frames across reloads. See the pairs under `logs/resumes/`. |
| `scripts/engine` | Run the game from source. Add `-- --sandbox --title` to play without accessing player saves or preferences. |
| `scripts/package --headless` | Build and verify the signed universal Mac app, including the long-session drawing resource check. |
| `scripts/preview 0.24.1 --headless` | Build the committed game as `dist/Romani ite domum Preview.app` with that preview version and its own save folder. Close the previous preview first; the script checks whether it is still running. Only the current build is kept. |
| `scripts/check-specs` | Check local documentation links and coverage of the index with Node.js. |
| `scripts/shot village --ticks=81` | Render an isolated 1440 × 900 game frame into `logs/village.png`. |
| `scripts/menus` | Take a picture of every window into `logs/Menus`. |
| `scripts/profile window` | Sample 180 frames after warm-up in nine scenes, including all five landscapes, at the fitted window size. Omit `window` to use 1440 × 900. |
| `scripts/engine --headless --script res://tests/timing.gd` | Measure regular and dispatch ticks and hash the final state of an expanded village. |

[Pixel art](artwork/SPEC.md) and [sound](game/audio/SPEC.md) include their generators. Playback and normal builds use the committed assets. The source lives at [github.com/hurrtz/romani-ite-domum](https://github.com/hurrtz/romani-ite-domum). There are no hosted builds.

## Credits and licence

The rules owe a great deal to [Return To The Roots](https://github.com/Return-To-The-Roots/s25client), the open source remake of The Settlers II, by its [contributors](https://github.com/Return-To-The-Roots/s25client/graphs/contributors). Its source showed how roads, carriers, building sites, garrisons, ships and many other things work, and gave many of the figures. Comments in the code and the design notes name the files each rule follows. Thank you!

This game is written from scratch in GDScript and JavaScript. It contains no files of The Settlers II and none of Return To The Roots, and has no connection to the owners of The Settlers.

- **Code and documentation:** Copyright (C) 2026 Tobias Winkler. Free software under the [GNU General Public License](LICENSE), version 2 or, at your option, any later version, like Return To The Roots. It comes without any warranty.
- **Pictures, sounds and music:** Copyright (C) 2026 Tobias Winkler, all rights reserved. They are not covered by the GPL.
- **Fonts:** [Cinzel](game/interface/fonts/Cinzel-OFL.txt) by Natanael Gama and [Alegreya Sans](game/interface/fonts/AlegreyaSans-OFL.txt) by Juan Pablo del Peral, both under the SIL Open Font License.
