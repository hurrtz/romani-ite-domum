# Interface — Spec

The screen follows Settlers II: a ledge with four buttons, and small windows that open where something was clicked. Everything else is the island. See the [design](DESIGN.md) for how it is built.

**Decision · 2026-12-23.** The owner dropped the earlier interface as a whole and chose a pale stone frame with a Greek key border, bronze rosettes and a sandy ground. Show only as much as is needed and follow Settlers II wherever it has an answer. The bar of goods, the corner map, the goal card, the captions, the handbook and the list of residents are gone. The charter with its goals and rewards stays as a page of the main menu.

## The screen

- **Ledge.** Map, main menu, building sites, messages. A red seal on the last button counts unread messages.
- **Tablet at the top.** Only while the game is paused, a building is watched from close by, or the neighbour's island is on show. A click goes back.
- **Quiet line above the ledge.** Says for three and a half seconds why an order could not be carried out. Nothing else appears unasked.
- **Pointer.** Six gold marks show the point under it. A picture shows what fits there while the building sites are on show.

## Windows

- A click on a building, a flag, a road, a free point, a village, a treasure, the old gate, a cairn or a ship opens its window beside it. Several buildings may be open at once. Of ground, road end, attack and "Destroy" only one is open at a time.
- Drag a window by its frame. It opens again where it was left and never leaves the screen. The cross, a right click and Escape close it. The game goes on behind it.
- Only a question that has to be answered first stops the clock.
- On a visit to the neighbour every window can be read and none takes orders.

| Window | What it holds | In RttR |
| --- | --- | --- |
| [Building site](ground.gd) | The buildings of each size that fit, the price of the one under the pointer, a flag | iwAction |
| [Flag and road](ground.gd) | Build a road, a waterway, geologist, scout, pull the flag down, pave or remove the road | iwAction |
| [End of a road](way.gd) | Set the flag that completes it, or give it up | iwRoadWindow |
| [Building](house.gd) | Picture, working time, goods, soldiers, the few orders it takes | iwBuilding, iwMilitaryBuilding |
| [Hall, storehouse, harbour](house.gd) | Goods, people, and what to collect, send away or refuse; expeditions | iwBaseWarehouse, iwHarborBuilding |
| [Destroy](raze.gd) | One question before a building burns | iwDemolishBuilding |
| [Research](research.gd) | The tree, what each discovery does and needs, what the scholar is at | — |
| [Ship](vessel.gd) | Cargo, course, found a colony | iwShip |
| [Village, treasure, gate, cairn](place.gd) | Gifts, trade, games, attack, fetch the chest, dig | — |
| [Attack](attack.gd) | On a village or an enemy building: how many go, the strong or the weak, and how often they would win | iwAttack |
| [Map](chart.gd) | The island with borders, roads and buildings; press to look there | iwMinimap |
| [Messages](mail.gd) | One at a time, the newest first | iwPostWindow |

**Decision · 2026-12-24.** Where [seasons matter](../core/SPEC.md#seasons-that-matter), a building that suffers says "Too cold: half speed" or "Too hot: half speed" in red under its state. The attack window adds a line when the weather helps or hinders one of the two sides, and another when [the ground](../core/SPEC.md#the-ground-of-a-fight) does. A garrison says in its window and before it is built what its ground means for your soldiers, in green or red. On New island the pointer over a people tells what its soldiers are like. New island has a row Seasons with "Cold and heat matter" and "Only to look at"; the first is chosen whenever the window opens. Without seasons the bathhouse appears in no list.

The [main menu](menu.gd) leads to Goods, Transport, Tools, Military, Ships, Inventory, Statistics, Production, Productivity, Buildings, Charter and Research, one picture each, and to Options with a bar below them.

**Decision · 2026-12-24.** Click an enemy building you can see to attack it. The window counts the soldiers within reach and says how often that many would win, by the rules of the fight itself. Options has a button to give up while other towns are on the island. It asks once, then your town burns. When a town falls, a window says whose it was; after your own you see the whole island and can watch on.

## Building

- Click a free point, choose a size and a building. The island shows its outline while the pointer rests on it. **R** turns the entrance, **Shift + R** turns it back.
- A building that does not fit stays pale and says why.
- **Space** shows every point with the largest size it takes, from flag to special, until it is pressed again.

## Roads

Press the road button of a flag, then click where the road should lead. Each click leads it on. A click on the road itself shortens it, a right click or Backspace takes one step back, Escape gives it up. A click on any flag completes it. A click on its end asks whether to set a flag there. Waterways work the same way across open water.

## Messages

**Decision · 2026-12-23.** The post brings what Settlers II brings: a storehouse, harbour or landmark is finished, a garrison is occupied or lost, land is lost, soldiers are attacked, a mine, well, fishery or quarry has nothing left, a geologist found something, a ship is built or has arrived, an expedition is ready, and what villages, treasures and the charter bring. Nothing is reported that can be seen in passing: no promotions, no change of the guard, no finished huts, no single deliveries. Write one plain sentence.

## Keys

| Key | What it does |
| --- | --- |
| Two-finger swipe, drag, WASD, arrows | Move across the island |
| Wheel, pinch | Zoom at the pointer |
| Q, Shift + Q | Turn the view |
| H | Back to the Hall |
| Space | Building sites |
| M, L, N, I | Main menu, map, messages, inventory |
| C | Names over the roofs, then how busy each house is |
| P | Pause |
| R, Shift + R | Turn the entrance of a new building |
| Backspace | Take back one step of a road |
| F2 or ⌘S | Save |
| F10, F11, F12 | Hide the interface, full screen, options |
| Escape | Close the top window, or open the options |

The word `winter` typed on the island unlocks the playtest controls: Option + 1 to 6 for the speed, F7 for the fog, F8 to open all research, and a Hall on any coast. F8 counts for this island only and opens nothing for good; the studies still take their time and goods.

## Title, islands and chapters

The title offers Continue, Campaign, New island, Treasury, Load, Options and Quit. [New island](fresh.gd) shows the real coast for the chosen settings and number. The [campaign](route.gd) lists five letters; a chapter opens when the gate of the one before it was reached. [Saving](saves_page.gd) has three places of its own beside the automatic save and the island before. An island from another version is named as such and its file is kept.

**Decision · 2026-12-24** (owner). [Advanced settings](advanced.gd) is a second page of New island with [nine choices](../core/SPEC.md#advanced-settings), each with an explanation under the pointer. One line at the bottom says when the first winter or heatwave comes. Usual settings sets everything back. The first page says how many are changed. The next island starts with the same choices. The first attack can only be chosen for a Land battle. [Check](advanced_test.gd).

**Decision · 2026-12-24** (owner). The [treasury](treasury.gd) shows all ten [artifacts](../core/SPEC.md#artifacts), keepsakes above, finds below. A click takes a piece along or leaves it at home; a fourth takes the place of the one chosen longest ago, and a new piece goes along by itself while there is room. Pieces of an open chapter show as a shadow with the place to look, later ones as a question mark. New island and the campaign show the three chosen ones beside Set sail, and nothing while the treasury is empty. The letter and the campaign page give the hint to the find. When a find is home, a [window](artifact.gd) says what it does without stopping the clock. The charter lists what stands beside the Hall. With the south-pointing spoon the building sites show signs with the ore of every place for a mine, and its window counts what lies within reach. [Check](treasury_test.gd).

**Decision · 2026-12-24** (owner). The [research window](research.gd) shows the tree in columns, the own branch on a darker field. Lines lead from a discovery to those that need it. Green with a tick is known, red with a bar is being studied, dark can begin with a click, pale waits for another one or for the campaign. Only subjects that hold something are shown. The panel below says what the discovery under the pointer does, what it needs and leads to, its goods, who studies and how long it takes. It opens from the main menu, the academy and the letter. An opponent’s academy in sight opens the same window for that town, to read only. The letter counts what its chapter has opened, and each people on New island shows how much of its tree is open. [Check](research_test.gd). **Decision · 2026-12-26.** Once a town holds the academy of another people, two arrows over the last column turn to their branch. The window of a captured house shows it as its builders made it and names them, and says so where it trains their soldiers or teaches their branch. [Check](../view/captured_test.gd).

**Decision · 2026-12-23.** Show Greeks, Egyptians, Parthians, Nabataeans, Dacians and Yayoi Japanese in a disabled Planned row on New island and in the last chapter. Only the original five communities have playable identities.

## Checks

[Windows and input](windows_test.gd), [roads](roads_test.gd), [every button of every page](pages_test.gd), [villages, ships, the neighbour and the post](affairs_test.gd). `scripts/menus` takes a picture of each window.

**Decision · 2026-12-23.** New island → Land battle → Opponents selects one to four rivals. Each row has an independent difficulty and a civilization or Random. Explicit repeats are allowed. Random draws from the remaining playable civilizations only on Set sail. The island chart marks the different starts with each side’s colour. Back preserves every choice. [Menu playthrough](opponents_test.gd).
