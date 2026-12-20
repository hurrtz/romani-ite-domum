# Romani ite domum — System design

## Runtime boundaries

```mermaid
flowchart LR
    Player --> Controls
    Controls -->|commands| Simulation
    Clock -->|fixed steps| Simulation
    Simulation -->|read model| Landscape
    Simulation -->|stock and status| Controls
    Simulation -->|weather and notices| Audio
    Controls -->|sound preferences| Audio
    Simulation <-->|versioned state| Saves[(Local saves)]
    Artwork --> Landscape
    Artwork --> Controls
    Score --> Audio
```

- A Godot [main scene](game/island.gd) owns the clock, current game, camera and user intent. It sends fixed steps to the [voyage](game/core/voyage.gd) and publishes a read-only view of the currently displayed town.
- The model owns all durable settlement state. World presentation and sound may interpolate, but never award goods, complete buildings or move the economic clock.
- Rendering projects square land cells onto a 2:1 isometric plane. World pixels and interface type have separate scales.
- Build tools and tests run outside the playable scene. Keep generated art needed by the game in version control.

## Model layers

`Village` owns topology, then `Economy` adds work and delivery, and `Charter` adds goals and exchange. `Voyage` and `Guild` specialize the same charter rules for the local player and optional competitor. All long-lived economic changes go through this model. See [the simulation design](game/core/DESIGN.md).

The HUD, camera, day and night renderer, and sound mixer observe the model each frame. The camera and in-progress deliveries persist with an island. Control selections are transient. Sound preferences belong to the local player across islands.

## Architecture decisions

| Date | Decision | Rationale and cost |
| --- | --- | --- |
| 2026-12-16 | Godot 4.5.1, GDScript and a local macOS app | Gives us native input, graphics, audio and a standalone export. Large simulations must be profiled for script cost. |
| 2026-12-16 | Separate deterministic simulation and visual time | Allows pause, fast-forward and reproducible headless playthroughs. Actors need interpolation between ticks. |
| 2026-12-16 | Keep behavior and architecture beside their owners | Domain changes stay reviewable through a root-to-leaf spec chain. The index must be maintained when boundaries move. |

**Decision · 2026-12-20.** Scale the real time entering the [fixed-step accumulator](game/island.gd) by one sixth to match the study walk. Share that conversion with road wear through the [calendar](game/core/calendar.gd). Preserve the ten steps in a game second, work recipes, transport times, old saves and interpolation. Keep autosave, input and speech on wall time. The [clock test](game/interface/tempo_test.gd) compares identical worlds, both islands and fractional time across speed changes.

**Decision · 2026-12-17.** The stored orientation of a building selects its single road connection. Use that same entrance for previews, routing and painting. Model a final walk through that entrance as part of the current delivery. Keep occupation of a relay place tied to an actual handoff. Preserve the direction of travel at a turn when placing people and goods.

**Decision · 2026-12-17.** Maintain one [three-dimensional ground surface](game/core/relief.gd) in grid space with a fixed orthographic view. Project it through the [terrain mesh](game/view/terrain_mesh.gd). The same triangles locate a shovel strike, a pedestrian, a route and a mouse click. Keep logical map coordinates in saves and on the chart.

## Expansion

**Decision · 2026-12-16.** Keep freight, work, garrisons and encounters in the fixed-step simulation. Separate the thing being shipped from the people shipping it so routes can change hands and survive road edits. Work sites and discovered locations own their progress. Presentation reads the same state to place people, show supplies and cue sounds. An old save must be upgraded in memory and validated before replacing a live game.

## Local packaging

**Decision · 2026-12-20.** Rename the project to Romani ite domum. The working folder is `~/Projects/romani-ite-domum`. Preserve the existing bundle identifiers and explicit save directories for both profiles. This keeps shortcuts and old islands tied to the same installation without copying player files. Read the actual executable name from each signed bundle. Check the current name and the earlier name for a running process before replacing one profile. A first upgrade retires the earlier name only after the new copy verifies. A second copy or unknown identifier blocks replacement. When only Preview has been upgraded, the Finder launcher keeps opening the installed regular Alderwake app. Only a fresh checkout with no regular app bootstraps a build.

[Tests](scripts/test) and [packaging](scripts/package) both [import the project](scripts/import) first so a clean checkout can load its assets. Check the export log for diagnostics and accidentally bundled test scripts. The packager exports into `build/`, verifies both CPU architectures, the ad hoc signature and bundle category, then requires distinct, clean release-mode captures of the island, title, campaign map, first objective and free play before replacing `dist/Romani ite domum.app`. **Decision · 2026-12-17.** Keep only the current build of each save profile. [Install](scripts/install-build) the signed game or isolated preview at its fixed path after the hidden launch checks. Refuse an unrelated bundle or a running copy. Retain the old app during replacement so a failed move or signature check can restore it, then discard it. Git records past revisions. Neither operation visits the player’s saves. The Finder launcher opens the app directly and can bootstrap a missing build. No remote service or signing account is involved.

**Decision · 2026-12-19.** For a background update, pass `--headless` to [package](scripts/package) or [preview](scripts/preview). Keep the export, signing, architecture, profile and installation checks. Run the signed executable with a temporary home and [exercise its main scene](scripts/check-launch.gd) in isolation. Check the title, a single-Hall start, the first campaign chapter and a visit to each rival after 3,870 steps. Use explicit exit codes and a completion marker because release builds omit assertions. This mode checks the packaged game without opening windows. Only the standard rendered run can verify the actual pixels.

## Session ownership

The main scene creates a fresh model on successful load or new island. It replaces camera and simulation together and resets transient controls. Save ownership remains in [storage](game/storage/DESIGN.md). Captures and `--sandbox` bypass player save reads and writes. Session tests point storage at disposable folders. The title reads the existing checkpoint and the independent [chapter journal](game/storage/journal.gd) without replacing either. Use the same game controller for campaign and free play. The island model owns chapter completion. The session owns unlocks and results across islands.

## Recording and profiling

**Decision · 2026-12-18.** Capture [menu screenshots](scripts/menus) through the same interactions as the interface tests. Pick named frames from the [review list](scripts/menu-pages.txt) and stage [save prompts and building tabs](game/tests/menu_gallery.gd) in an isolated scene. Check the observed dialogs against the menu dispatcher before updating the [local gallery](scripts/menus.html). Identical frames share one image and retain both captions. This records menu coverage independently of the installed Mac playtest.

**Decision · 2026-12-18.** Keep background verification during owner playtests headless. Review saved images for visual context. A Mac gallery refresh starts several rendered Godot instances and the app launch checks start the exported game. Even with `open -gj` and a position outside the display, those windows have interrupted play. Distinguish the revision of the last rendered captures from any newer headless checks.

**Decision · 2026-12-16.** Use a disposable game scene to measure frames and record a tour. In [the tour](game/tests/tour.gd) a scripted player issues the ordinary commands on the starting island. Skip waiting periods by advancing the actual simulation. No free inventory or substitute visuals. Capture at 30 fps using Godot Movie Maker. FFmpeg encodes the local MP4, fades out the last scene and verifies both streams decode before replacing the previous preview. Recording and profiling require no player saves.

**Decision · 2026-12-17.** Play the [full island](game/tests/full_town.gd) in a [temporary directory](scripts/stage-town) for the [longer tour](scripts/tour) and the [fair profile](scripts/profile). Keep a snapshot at the end of four fairs and one on the next delegation’s approach. The tour also includes a fresh village, a work site and a garrison. Find jobs on the production clock and keep chapter titles outside the playable scene. Check the recording’s length, chapters, pictures and stereo audio before replacement. Remove the intermediate movie and both saves on exit.

Compare the same gathering from four viewpoints at both speeds. The [profiler](game/tests/profile.gd) counts a frame only if the renderer produced it. Use 45 warm-up frames, 180 measured frames and report the median, 95th percentile and maximum duration. On macOS sample the game process’s own resident memory. The Metal texture counter could wrap after a change of scene.

**Decision · 2026-12-17.** Record the [recruitment guide](game/tests/border_tour.gd) in Free play using Generous supplies and ordinary barter at the Hall. Check the real rosters and territory at each cut. Highlight the interface and the extra plots in a separate overlay. The captain’s [spoken lines and switchable captions](artwork/border-guide.mjs) share a timeline. Keep these out of the app to avoid interrupting play. If the starting layout, route selection or shift timing changes, run `scripts/guard-tour --probe` and review the cuts before recording again.

**Decision · 2026-12-18.** Trade opening planks for cloth and build a sawmill to replace those planks. Buy a loaf with fish after the barracks opens so the first class can run even after household suppers. Forecast each real guard arrival in a private copy and cut to the last part of the walk. Fixed departure times put the new border behind the narration when the approach to a post changed.

**Decision · 2026-12-17.** Run the [rendered replay checks](scripts/check-resumes) on the Mac after visual changes. Headless checks can assert equal positions and timers. The additional run compares the pixels on either side of a restore with the same interface visibility, at a fixed window size and using isolated saves. Keep before and after frames under `logs/resumes/`.

**Decision · 2026-12-17.** Import assets serially in the [project](game/project.godot). A clean Godot 4.5.1 import on the Mac crashed in the WAV importer during concurrent resource saves. Keep the setting local to the project and limited to editor import. Clean [test](scripts/test) runs include the entire audio library.

**Decision · 2026-12-17.** The island owns the population. Workplace roles refer to residents whose identities survive walking home and later recall. Fresh carrier records last from dispatch at the Hall until the return to its door. People remain simulation records. The scene can track a shipment, a workplace or a party. It never uses a resident ID as an input target.

**Decision · 2026-12-17.** Give each landscape its own headlands and inlets. Derive coast geometry from the saved seed and settings for the simulation, chart, sea routes and painting. Leave the eastern landing, the starting district and the economic rules shared. The initial setting preserves the existing Meadow shores. Keep the original shoreline on loading an older campaign as well as a free island.

## Further design

- [Projection, lighting and activity](game/view/DESIGN.md)
- [Command handling and screen layout](game/interface/DESIGN.md)
- [Save validation and recovery](game/storage/DESIGN.md)
- [Verification entry points](DOCS_INDEX.md)

**Decision · 2026-12-17.** Use Godot’s Mobile renderer for this 2D game on macOS. This selects native Metal on the playtest Mac. A 144-resident town at 4× reached the 60-frame cap in the busiest street view at 2880 × 1800. The earlier OpenGL compatibility renderer averaged about 48 there. Keep the engine’s automatic fallback on other hardware. Test the actual drawable, including reloads in all seasons. Screenshots from different rendering backends can differ slightly at blended edges.

**Decision · 2026-12-18.** Keep one serial asset build and import in [the test runner](scripts/test). The growing set of island simulations can run independently via `ALDER_TEST_JOBS`. Default to one worker. Include both folder and filename in each process and engine log so two scenarios sharing a name cannot overwrite each other's diagnostics.

## One map for the simulation and the pointer

**Decision · 2026-12-20.** Use the three undirected edges of the terrain triangles in [Grid](game/core/grid.gd). A second diagonal would cross a face without meeting a point. Keep the integer addresses and camera quarter turns. Camera bearings and sprite facades describe views, while the six world edges determine movement. Resolve ground hits by the distance to the projected, raised vertices. Share the result between the preview and the click. Start [fresh slots](game/storage/SPEC.md) because rerouting existing journeys could invalidate deliveries, buildings and reserved goods.
