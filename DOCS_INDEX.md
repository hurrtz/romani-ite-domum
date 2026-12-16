# Docs index

Start with the [project spec](SPEC.md), [system design](DESIGN.md) and [working rules](AGENTS.md). Follow the relevant rows below. The specs and designs own the decisions. This index only points to them.

| Area | Behavior | Design and implementation |
| --- | --- | --- |
| Game | [Product, goals and terms](SPEC.md) | [System architecture and decisions](DESIGN.md) |
| World and economy | [Island rules](game/core/SPEC.md) | [Simulation](game/core/DESIGN.md) |
| Art | [Art direction and sheet contracts](artwork/SPEC.md) | [Pixel routines](artwork/pixels.mjs) |
| Landscape | [Visual behavior](game/view/SPEC.md) | [Terrain and animation](game/view/DESIGN.md) |
| Controls | [Input and overlays](game/interface/SPEC.md) | [Commands and hit testing](game/interface/DESIGN.md) |
| Saves | [Durability](game/storage/SPEC.md) | [Format and recovery](game/storage/DESIGN.md) |
| Sound | [Island sound and music](game/audio/SPEC.md) | [Score](artwork/sound.mjs) and [playback](game/audio/sound.gd) |

[Four shores implementation checklist](docs/specs/four-shores/tasks.md) tracks work in progress.

## Verification entry points

| Question | Where to check |
| --- | --- |
| Can all three openings reach the light? | [Charter playthroughs](game/core/charter_test.gd) and [opponent checks](game/core/voyage_test.gd) |
| Do trips and stock agree? | [Sections](game/core/sections_test.gd), [relays](game/core/relay_test.gd), [conservation](game/core/economy_test.gd), [allocation](game/core/stock_test.gd) and [route weights](game/core/paving_test.gd) |
| Can the player change the layout safely? | [Roads and salvage](game/core/logistics_test.gd), [map indicators](game/view/plans_test.gd) and [input](game/interface/interaction_test.gd) |
| Can the starting village support the new businesses? | [Production, feasts and orders](game/tests/workshop_town_test.gd), [layout](game/tests/workshop_town.gd) and [input paths](game/interface/interaction_test.gd) |
| How does the ship launch? | [Site survey and delivery stages](game/core/shipyard_test.gd), [voyage UI](game/interface/crossing_test.gd) and [coastline checks](game/view/activity_test.gd) |
| Can an interrupted island resume? | [Backup and equality checks](game/storage/saves_test.gd), [session lifecycle](game/storage/session_test.gd) and [large town](game/tests/growth_test.gd) |
| How are builds and performance checked? | [Mac packaging](scripts/package), [simulation timing](game/tests/timing.gd), [rendering](scripts/profile) and [gameplay tour](scripts/tour) and [workshop gallery](scripts/gallery) |
