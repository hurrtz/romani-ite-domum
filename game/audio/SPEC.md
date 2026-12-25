# Island sound — Spec

`node artwork/sound.mjs` composes Homewaters, the island's instrumental theme, with soft plucked strings and a reed melody. It also synthesizes the cove, birds, rain, a wood tap, construction and completion cues. Node and FFmpeg with libmp3lame are needed only to rebuild these tracks. Playback uses Godot assets, offline.

**Decision · 2026-12-16.** Use original music with independent music and effects controls. Keep ambience below the melody and use brief effects to mark deliberate actions. Do not change the Mac's audio settings.

## Playback

**Decision · 2026-12-16.** On exit stop all players, detach the streams and give the mixer four frames and at least 180 ms of wall time to release them. The scene clock can catch up rapidly after a long simulation step. Use the same [mixer drain](sound.gd) in the playable scene, audio tests, live gallery, tour and frame sampling. The mix recording deliberately exits with active dialogue and effects.

`sound.gd` mixes five instrumental pieces with the cove, night and rain. Fade rain in with the weather and lower music and outdoor levels while reading. Store player switches and levels in `user://preferences.cfg`, separate from island saves. Still captures use silent output. The movie tour records its own mix. Both leave player preferences untouched. Stop and detach active streams before closing the game so the mixer releases them.

## Community themes

**Decision · 2026-12-16.** Let each community open the five-piece rotation with its own theme. Sunlit Arcades, Indigo Tide, The Long Snow, Silk River and Homewaters play in that order, wrapping to the first piece. Use the player's settlement for the score, including while visiting the neighbour. Use the visible sky for rain, cove birds and insects. Let a piece finish in real time regardless of simulation speed. Lower the score four decibels while the player reads a page.

Run `node artwork/shores.mjs` for the four new themes and the night ambience. Both score scripts share [instruments](../../artwork/instruments.mjs). Only cove, rain and moonbay loop. Other tracks advance on the player's end signal. The [mixer test](sound_test.gd) seeks to the end of each recording and checks the next track.

## No voices

**Decision · 2026-12-23.** The villagers’ lines and their captions went with the old interface, after the recorded voices on 2026-12-22. The game ships no speech, no captions and no speech tool. A bell or a fanfare marks a new message.

## Work and travel

**Decision · 2026-12-17.** Sound the Hall bell on the first full swing four ticks into each dusk or dawn. Skip the initial landing. Leave this bronze tone in the same mix as outdoor work. Keep it separate from notification sounds so the camera controls its audibility. The [signal test](../view/signals_test.gd) checks skipped ticks, distance and reloading the swing.

**Decision · 2026-12-16.** Use positional mono samples from [work-sounds.mjs](../../artwork/work-sounds.mjs) for events around the camera. [Work](work.gd) follows each active recipe and harvest clock, delivery, sailing and battle round. A short gap between background sounds, individual limits and a preference for a selected workshop keep a busy village intelligible. Muting effects stops these sources immediately. Paused jobs never trigger new sounds. The country trades sound at the blow they are drawn with: the spade in wet clay, the turning wheel, the rake in the salt, milk in the pail, the paddle in the curd, a plucked fruit, the screw of the press and the knife on the board. Their generators write the times.

**Decision · 2026-12-17.** Match the scratch of a pen, the cord, the handover and the turn of a wheel to the four actions at the exchange. Coordinate the breath and glass chime with the hot bulb and framed pane. Use loose grains against the sand sieve and a thread pull for the leather collar. At the merchant's counter use pen strokes, a payment and the thud of a stamp. Check sound marks for all job types against the corresponding recipe duration. Allow the same material sounds to recur across trades.

**Decision · 2026-12-23.** Crackle every nine ticks of a visible, nearby fire. Use the [fire’s progress](../core/fire.gd) to stop when it goes out in rain. This keeps the sound in step with the flames without speeding up the recording. [Check both sides of the transition](work_test.gd).

**Decision · 2026-12-24.** A heated bathhouse crackles every thirteen ticks with the same samples as a fire. In the heat water splashes as the jar is emptied into the pool.

Rebuild the library with `node artwork/work-sounds.mjs` and `scripts/import`. [Check art](../../scripts/check-art) compares these WAVs byte for byte. [Activity tests](work_test.gd) exercise working and idle sites, offscreen culling and live mute. Stop, clear and detach the streams on normal exit, allowing the mixer to complete its next buffer.

**Decision · 2026-12-16.** Use a passing hoofbeat for the caravan and a jingle when the merchant hands over the payment. During a match, hear boots, rope and applause. In every battle each blow sounds once when it lands, where the two are fighting. **Decision · 2026-12-25.** What is heard is what is seen: a shield struck, blades that clash, a stroke through the air, a hit, and in the end a soldier falling in arms. [Visit checks](visits_test.gd) cross event boundaries by up to seven ticks and require one payment per trade and a separate sound for each round. When following a party favour its sounds over incidental traffic. Keep ordinary volume and repetition limits.

**Decision · 2026-12-17.** Track planting and timber work at the plot. Hear two shovel strokes, earth raked back over the roots and water poured when the sapling is in. The [planting walkthrough](../view/planting_test.gd) checks the sequence for a meadow and a stump across all four communities.

**Decision · 2026-12-17.** Time two quiet footfalls on leaf litter to the tracking phase. Place the sound of the bush and departing birds at the actual grazing spot. Cloth moves as the hunter wraps the parcel. The final tap sounds at the hut.

**Decision · 2026-12-17.** At a building site, cue earth moving at the impact of each shovel stroke. Leave the walks between cuts quiet. Sound the loaded winch once at the start of the upward turn. Let the pawl accelerate slightly with the rope. Its quiet creak and clicks take precedence over another construction sound on the same tick. The two carpenters have distinct heads and impact times. Hold their tools between swings. While carrying a wall, replace both hammers with the sound of timbers straining and the sill settling in place. The [sound check](work_test.gd) follows each [lift](../core/assembly.gd) over the complete set of designs.

**Decision · 2026-12-17.** Time the sound of each cut from the [woodland swing](../core/woodland.gd). Use the same point in the swing for the visible chips and the first split in a group of branches. The [felling test](../view/felling_test.gd) checks each strike on both sides of the tree and the silence immediately beforehand.

