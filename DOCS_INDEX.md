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

See the [Four shores checklist](docs/specs/four-shores/tasks.md) for the first expansion and [Island life](docs/specs/island-life/tasks.md) for the follow-up playtest. [People and places](docs/specs/people-and-places/tasks.md) covers the continuing graphics, movement and playability review. [The island fair](docs/specs/island-fair/tasks.md) covers the market for surplus goods, new enterprises and the long game.

[Residents](docs/specs/residents/tasks.md) follows the owner’s playtest on pace, staffing, homes and tools. [Streets and entrances](docs/specs/streets/tasks.md) covers orientation, handoffs, load size and walking routes. [Harbour Square](docs/specs/harbour-square/tasks.md) tracks the new Hall, movement, garrisons and occupied flag places. [The opening village](docs/specs/old-town/tasks.md) tracks the older home and workshop illustrations. [Highlands](docs/specs/highlands/tasks.md) covers elevation, construction, resource extraction, surveying, roads and building scale. [The frontier](docs/specs/frontier/tasks.md) covers site sizes, visibility, arms, recruitment and playtest commands.

[Planning a town](docs/specs/town-planning/tasks.md) records the 0.20.0 Mac playtest, the Return To The Roots comparison and the checks for town planning, roads, the Hall, camera and artwork.

[Founding a town](docs/specs/founding/tasks.md) covers the 0.21.0 Free play opening, storage and the next playtest requests.

[Romani ite domum](docs/specs/romani/tasks.md) connects the upstream rules review to the island decisions, exceptions and executable checks for roads, siting, work and combat.

## Verification entry points

| Question | Where to check |
| --- | --- |
| How do I start a chapter or free play? | [Title](game/storage/launch_test.gd), [island settings](game/interface/free_play_test.gd), [campaign](game/interface/campaign_test.gd) and [results](game/storage/chapters_test.gd) |
| Can all three openings reach the light? | [Charter playthroughs](game/core/charter_test.gd) and [opponent checks](game/core/voyage_test.gd) |
| Do trips and stock agree? | [Sections](game/core/sections_test.gd), [relays](game/core/relay_test.gd), [conservation](game/core/economy_test.gd), [allocation](game/core/stock_test.gd) and [route weights](game/core/paving_test.gd) |
| Can the player change the layout safely? | [Roads and salvage](game/core/logistics_test.gd), [map indicators](game/view/plans_test.gd) and [input](game/interface/interaction_test.gd) |
| Can the starting village support the new businesses? | [Production, feasts and orders](game/tests/workshop_town_test.gd), [layout](game/tests/workshop_town.gd) and [input paths](game/interface/interaction_test.gd) |
| What happens at a frontier? | [Recruitment walkthrough](scripts/guard-tour), [garrisons](game/core/garrison_test.gd), [expeditions](game/core/expedition_test.gd), [muster](game/interface/council_test.gd) and [treasury](game/interface/treasury_test.gd) |
| What can a united island do? | [Five playthroughs, one file per community](game/tests/unification_test.gd), [trade rotations](game/core/exchange_test.gd), [friendly matches](game/core/games_test.gd) and [return visits](game/interface/partners_test.gd) |
| How do work, freight and parties move? | [Tree routes](game/view/prospect_test.gd), [busy flags](game/view/lanes_test.gd), [military parties](game/view/march_test.gd), [caravans](game/view/caravan_test.gd) and [festival replay](game/view/festivals_test.gd) |
| Where can I find something? | [Handbook](game/interface/handbook_test.gd), [island chart](game/interface/chart_test.gd), [building panels](game/interface/inspection_test.gd) and [production maps](game/interface/recipes_test.gd) |
| Can I hear it? | [Events](game/audio/work_test.gd), [captions](game/audio/captions_test.gd), [settings](game/interface/audio_test.gd) and [mix recording](scripts/check-mix) |
| How does the ship launch? | [Site survey and delivery stages](game/core/shipyard_test.gd), [voyage UI](game/interface/crossing_test.gd) and [coastline checks](game/view/activity_test.gd) |
| Can an interrupted island resume? | [Backup and equality checks](game/storage/saves_test.gd), [session lifecycle](game/storage/session_test.gd) and [large town](game/tests/growth_test.gd) |
| How are builds and performance checked? | [Mac packaging](scripts/package), [simulation timing](game/tests/timing.gd), [rendering](scripts/profile) and [gameplay tour](scripts/tour) and [workshop gallery](scripts/gallery) |
