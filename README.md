# Alderwake

A private, offline settlement game for macOS. Run a small island economy, watch carriers deliver each load, supply visiting ships and light the coast.

## Play

Open `dist/Alderwake.app` in Finder. [Play Alderwake.command](Play%20Alderwake.command) also opens the game and can build it on a fresh checkout. The game runs without the editor or additional game files.

1. Click **First planks** and place a sawmill on a green dot. Carriers will deliver the timber and stone. New sites get a road automatically.
2. Select a good in the top bar to see where it comes from and which sites are waiting. Click a carrier to follow their route. The ledger also offers imports.
3. Build a windmill and bakery, then cottages and a trading quay. Follow the charter to light the lighthouse. **The Long Crossing** offers an optional shipyard project afterward.

**Escape → New island** offers a guided village, a bare shore or a race against Gullhaven. The race runs two independent economies on matching islands. Visit Gullhaven to watch the other village work.

| Action | Control |
| --- | --- |
| Move and zoom | Drag, WASD, arrows, pinch or wheel |
| Return to the hall | H |
| Pause and change speed | Space, 1, 2 or 4 |
| Build, repeat or cancel | B, Shift-click, right-click or Escape |
| Lay roads or clear plots | R or X |
| Inspect or pave a road | Click a road with no tool active |
| Traffic, ledger or charter | T, L or C |
| Help or island menu | ? or Escape |
| Hide controls or toggle full screen | F10 or F11 |
| Save now | ⌘S or F5 |

The game resumes the autosave at launch. **Escape → Save or load** offers three manual slots and the previous island checkpoint. Save files live under `~/Library/Application Support/Alderwake/saves`. Starting another island replaces the previous island checkpoint.

The condensed playthrough at `dist/Alderwake-tour.mp4` uses a fresh island and skips waiting time. The app and movie are local build products.

## Work on the game

Read [the living spec index](DOCS_INDEX.md) for the product, system design, decisions and relevant checks. The Godot project opens at [game/project.godot](game/project.godot).

| Command | Purpose |
| --- | --- |
| `scripts/setup` | Download and verify the pinned Godot 4.5.1 editor and Mac export template in `.tools`. Initial download is about 1.5 GB. |
| `scripts/test` | Import resources and run the headless suites with isolated saves. |
| `scripts/engine` | Run the game from source. Add `-- --sandbox` to play without accessing player saves or preferences. |
| `scripts/package` | Build and verify the local ad hoc signed universal Mac app. |
| `scripts/check-specs` | Check local documentation links and coverage of the index with Node.js. |
| `scripts/shot village --ticks=81` | Render an isolated 1440 × 900 game frame into `logs/village.png`. |
| `scripts/profile window` | Sample 180 frames after warm-up in five scenes at the fitted window size. Omit `window` to use 1440 × 900. |
| `scripts/engine --headless --script res://tests/timing.gd` | Measure regular and dispatch ticks and hash the final state of an expanded village. |
| `scripts/tour` | Record a new gameplay preview using Godot and FFmpeg with H.264 and AAC support. |

[Pixel art](artwork/SPEC.md) and [sound](game/audio/SPEC.md) include their generators. Playback and normal builds use the committed assets. No publishing or external hosting is configured.
