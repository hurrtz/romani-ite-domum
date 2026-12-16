# Island sound — Spec

`node artwork/sound.mjs` composes Homewaters, the island's instrumental theme, with soft plucked strings and a reed melody. It also synthesizes the cove, birds, rain, a wood tap, construction and completion cues. Node and FFmpeg with libmp3lame are needed only to rebuild these tracks. Playback uses Godot assets, offline.

**Decision · 2026-12-16.** Use original music with independent music and sound switches. Keep ambience below the melody and use brief effects to mark deliberate actions. Do not change the Mac's audio settings.
