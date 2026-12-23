# Interface — Design

```mermaid
flowchart LR
    Event --> Hit{What lies on top}
    Hit -->|Frame| Move[Move the window]
    Hit -->|Button| Act[game.act]
    Hit -->|Island| Click[world_click]
    Act -->|".command"| Page[page of that window]
    Act -->|about a place| Orders[orders.gd]
    Act -->|view and clock| Island[island.gd]
    Click --> Hud[hud.open]
    Orders --> Model
    Page --> Model
```

- [stone.gd](stone.gd) draws: frame, nameplate, buttons, sliders, pictures of goods and buildings. Every drawn button registers its rectangle, command and hover text in the same step, so what is seen is what can be hit.
- [hud.gd](hud.gd) manages the windows from back to front, the ledge, the tablet and the quiet line.
- [page.gd](page.gd) is what stands inside a window. A page knows its subject, says how large it is, draws itself, and closes by itself when its subject is `gone()`. A command that starts with a full stop comes back to the page's own `act()`.
- [orders.gd](orders.gd) carries out orders that concern one place. Each command names its place, so it means the same from any window, and refuses while visiting.
- [facts.gd](facts.gd) says in words how a building is doing. [labels.gd](labels.gd) writes names over the roofs. [point_cursor.gd](point_cursor.gd) marks the point under the pointer.
- `island.gd` owns the clock, camera, input and saves. It knows no page by name except where a rule of the game opens one.

**Decision · 2026-12-23.** [Godot 4.8 on macOS](https://github.com/godotengine/godot/blob/4.8-stable/platform/macos/godot_content_view.mm#L841-L857) passes precise trackpad deltas through in pixels. [Godot 4.5.1](https://github.com/godotengine/godot/blob/4.5.1-stable/platform/macos/godot_content_view.mm#L826-L841) scaled them by 0.03. For a swipe over the island, use 0.66 viewport pixels per input pixel to preserve the old gain of 22 × 0.03. Apply the zoom conversion once in [the input handler](../island.gd). [Window tests](windows_test.gd) measure projected travel at three zoom levels and verify that a swipe over a window leaves the island still.

**Decision · 2026-12-23.** Windows are addressed by a key such as `house/9112`, `shares` or `ask/exit_error`. The first part names the page, the rest is its subject. Opening a key that is already open brings it to the front.

**Decision · 2026-12-23.** Draw each pixel of the art on whole pixels of the screen, as long as that changes the size of the interface by less than a fifth. Pictures of goods and buildings exist in two sizes, so none has to be scaled down between whole steps. Pointer positions are divided by the same ratio once, in `here()`.

**Decision · 2026-12-23.** Pages read the simulation and keep no copy of it. Selections that outlive a window, such as the tab of the building window, are static variables of the page and never saved. Read messages are remembered for the session only.

**Decision · 2026-12-23.** The outline of a building under the pointer belongs to the page: `ghost()` returns the place, the kind and the side, and the [plans layer](../view/plans.gd) draws it. The simulation answers every question about what fits.

**Decision · 2026-12-23.** The [map](cartography.gd) paints each triangle of the ground in its own terrain, with light from the upper left over the mountains, and keeps the paper until the ground or the stumps change. Borders, roads and buildings are drawn over it. The same drawing serves the preview of a new island.

**Decision · 2026-12-23.** Type is Cinzel for names of windows and Alegreya Sans for everything else, both under the Open Font License. The licence texts are exported with the game.

**Decision · 2026-12-23.** The interface tests stop the island's own frames and draw only the windows. That lets [one of them](pages_test.gd) press every button of every page over a real town and check that each lies inside its window, that the game knows its command and that the town can still be saved.

## Kept from before

**Decision · 2026-12-16.** Scale the window by the density of the display and fit whole multiples of 16 × 10 into the usable area. Captures keep the requested size; `--fit-window` tries the real one.

**Decision · 2026-12-16.** Captures and scripted scenes switch live input off. The world and the interface read the same staged pointer, so a mouse moved elsewhere changes nothing in a recorded frame.

**Decision · 2026-12-16.** A visit shows the neighbour's town through the same pages. The home camera waits, and a save taken meanwhile restores the home camera and both towns.

**Decision · 2026-12-23.** The [community list](../core/communities.gd) keeps planned names separate from the numbered playable cultures. Draw them with the standard disabled button so the title never requests an unavailable Hall image and existing culture numbers in saves remain stable.

The [New island page](fresh.gd) keeps four draft rows so that decreasing and increasing the count preserves the player’s choices. The preview generates terrain and claims using only the number of active rows. The game passes those rows to the voyage on embarkation. Continue uses the resolved civilizations in the save. A new voyage starts from the original choices, so Random draws again.
