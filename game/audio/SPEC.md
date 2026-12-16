# Island sound — Spec

`node artwork/sound.mjs` composes Homewaters, the island's instrumental theme, with soft plucked strings and a reed melody. It also synthesizes the cove, birds, rain, a wood tap, construction and completion cues. Node and FFmpeg with libmp3lame are needed only to rebuild these tracks. Playback uses Godot assets, offline.

**Decision · 2026-12-16.** Use original music with independent music and sound switches. Keep ambience below the melody and use brief effects to mark deliberate actions. Do not change the Mac's audio settings.

## Playback

`sound.gd` mixes the theme and two weather beds. Fade rain in with the weather and lower music and outdoor levels while reading. Store player switches in `user://preferences.cfg`, separate from island saves. Still captures use silent output. The movie tour records its own mix. Both leave player preferences untouched. Stop and detach active streams before closing the game so the mixer releases them.
