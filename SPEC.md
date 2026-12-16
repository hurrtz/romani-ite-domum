# Alderwake — Project spec

A private, offline island settlement game for macOS. Grow a coastal hamlet by laying paths, solving shortages and watching a community turn raw materials into finished goods. Aim for detailed, high-resolution pixel art, legible at a glance and rewarding up close.

## Experience

- Direct the settlement by placing buildings, connecting roads and changing priorities. Residents choose their own trips.
- Every consignment has an origin, a destination and a visible journey. A stalled workshop should tell you what it needs.
- Start with a working village. Extend its timber and food supply, trade with visiting ships, and restore the island light. Keep building after the light is lit.
- Make the island interesting to watch when the player puts the mouse down. Keep logistics tools optional and the landscape readable.
- Use original art, world layout, audio, interface and scenarios. No external game files, account or network are needed for play.

## Shared terms

| Term | Meaning |
| --- | --- |
| Hall | Main store and center of the initial territory |
| Site | A building awaiting supplies or construction |
| Carrier | A resident assigned to move one consignment at a time |
| Territory | Land available for building, extended by local infrastructure |
| Charter | Seven milestones guiding development through the lighthouse |
| Shell | Currency earned from trade and milestones, spent on imports and paving |
| Wayhouse | A building that claims neighbouring territory for the village |
| Gullhaven | The independent settlement competing in the optional harbour race |

## Decisions

- **Decision · 2026-12-16.** Use high-resolution pixel art with an isometric projection and modern camera controls. Small moving figures make logistics readable while the player watches the village.
- **Decision · 2026-12-16.** A coastal charter gives production chains a shared purpose and an ending without forcing the player to leave a successful town. The first target is a playable single-player economy. Multiplayer and a story campaign are outside this first scenario.

## Ways to play

Start with the guided village, settle a bare shore or race a computer-controlled neighbour. The [island spec](game/core/SPEC.md) owns the rules, opening stock and trade sequence. The race uses independent economies on matching terrain. All modes remain local single-player games.

## After the lighthouse

**Decision · 2026-12-16.** Add a voluntary shipbuilding project after the charter. Build beyond the original boundary and send a vessel on the Long Crossing. This gives the player a reason to run a longer supply network while keeping the first seven goals and the race finish within reach of a small village.

## Domain ownership

- [Island rules](game/core/SPEC.md) define placement, the workforce, cargo, trade and the race.
- [Controls](game/interface/SPEC.md) define player actions, navigation and inspection.
- [World presentation](game/view/SPEC.md), [artwork](artwork/SPEC.md) and [sound](game/audio/SPEC.md) define how activity is shown and heard.
- [Persistence](game/storage/SPEC.md) defines the promises made when leaving and resuming a settlement.

**Open question · Owner playtest.** Does the starter charter give enough guidance and time to enjoy watching the village? Automated runs verify completion. The owner’s first session will inform pacing.
