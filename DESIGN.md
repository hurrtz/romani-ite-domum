# Alderwake — System design

## Runtime boundaries

```mermaid
flowchart LR
    Player --> Controls
    Controls -->|commands| Simulation
    Clock -->|fixed steps| Simulation
    Simulation -->|read model| Landscape
    Simulation -->|stock and status| Controls
    Simulation <-->|versioned state| Saves[(Local saves)]
    Artwork --> Landscape
    Artwork --> Controls
```

- A Godot main scene owns the clock, current game, camera and user intent.
- The model owns all durable state. World presentation and sound may interpolate, but never award goods, complete buildings or move the economic clock.
- Rendering projects square land cells onto a 2:1 isometric plane. World pixels and interface type have separate scales.
- Build tools and tests run outside the playable scene. Keep generated art needed by the game in version control.

## Architecture decisions

| Date | Decision | Rationale and cost |
| --- | --- | --- |
| 2026-12-16 | Godot 4.5.1, GDScript and a local macOS app | Gives us native input, graphics, audio and a standalone export. Large simulations must be profiled for script cost. |
| 2026-12-16 | Separate deterministic simulation and visual time | Allows pause, fast-forward and reproducible headless playthroughs. Actors need interpolation between ticks. |
| 2026-12-16 | Keep behavior and architecture beside their owners | Domain changes stay reviewable through a root-to-leaf spec chain. The index must be maintained when boundaries move. |
## Local packaging

[Tests](scripts/test) and [packaging](scripts/package) both [import the project](scripts/import) first so a clean checkout can load its assets. Check the export log for diagnostics and accidentally bundled test scripts. The packager exports into `build/`, verifies both CPU architectures, the ad hoc signature and bundle category, then requires a clean release-mode capture before replacing `dist/Alderwake.app`. The previous build is kept in an ignored staging directory. The Finder launcher opens the app directly and can bootstrap a missing build. No remote service or signing account is involved.

## Session ownership

The main scene creates a fresh model on successful load or new island. It replaces camera and simulation together and resets transient controls. Save ownership remains in [storage](game/storage/DESIGN.md). Captures and `--sandbox` bypass player save reads and writes. Session tests point storage at disposable folders.

## Recording and profiling

**Decision · 2026-12-16.** Use a disposable game scene to measure frames and record a tour. In [the tour](game/tests/tour.gd) a scripted player issues the ordinary commands on the starting island. Skip waiting periods by advancing the actual simulation. No free inventory or substitute visuals. Capture at 30 fps using Godot Movie Maker. FFmpeg encodes the local MP4, fades out the last scene and verifies both streams decode before replacing the previous preview. Recording and profiling require no player saves.
