# Docs index

Start with the [project spec](SPEC.md), [system design](DESIGN.md) and [working rules](AGENTS.md). Follow the relevant rows below. The specs and designs own the decisions. This index only points to them.

| Area | Behavior | Implementation |
| --- | --- | --- |
| Game | [Product, goals and terms](SPEC.md) | [System architecture and decisions](DESIGN.md) |
| World and economy | [Island rules](game/core/SPEC.md) | [Simulation](game/core/DESIGN.md) |
| Art | [Art direction and sheet contracts](artwork/SPEC.md) | [Pixel routines](artwork/pixels.mjs) |
| Landscape | [Visual behavior](game/view/SPEC.md) | [Terrain and animation](game/view/DESIGN.md) |
| Controls | [Input and overlays](game/interface/SPEC.md) | [Commands and hit testing](game/interface/DESIGN.md) |
| Saves | [Durability](game/storage/SPEC.md) | [Format and recovery](game/storage/DESIGN.md) |
| Sound | [Island sound and music](game/audio/SPEC.md) | [Score and effects](artwork/sound.mjs) |
