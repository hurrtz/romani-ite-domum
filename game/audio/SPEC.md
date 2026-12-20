# Island sound — Spec

`node artwork/sound.mjs` composes Homewaters, the island's instrumental theme, with soft plucked strings and a reed melody. It also synthesizes the cove, birds, rain, a wood tap, construction and completion cues. Node and FFmpeg with libmp3lame are needed only to rebuild these tracks. Playback uses Godot assets, offline.

**Decision · 2026-12-16.** Use original music with independent music, effects and voice controls. Keep ambience below the melody and use brief effects to mark deliberate actions. Do not change the Mac's audio settings.

## Playback

**Decision · 2026-12-16.** On exit stop all players, detach the streams and give the mixer four frames and at least 180 ms of wall time to release them. The scene clock can catch up rapidly after a long simulation step. Use the same [mixer drain](sound.gd) in the playable scene, audio tests, live gallery, tour and frame sampling. The [mix recording](../tests/mix.gd) deliberately exits with active dialogue and effects.

`sound.gd` mixes five instrumental pieces with the cove, night and rain. Fade rain in with the weather and lower music and outdoor levels while reading. Store player switches and levels in `user://preferences.cfg`, separate from island saves. Still captures use silent output. The movie tour records its own mix. Both leave player preferences untouched. Stop and detach active streams before closing the game so the mixer releases them.

## Community themes

**Decision · 2026-12-16.** Let each community open the five-piece rotation with its own theme. Sunlit Arcades, Indigo Tide, The Long Snow, Silk River and Homewaters play in that order, wrapping to the first piece. Use the player's settlement for the score, including while visiting the neighbour. Use the visible sky for rain, cove birds and insects. Let a piece finish in real time regardless of simulation speed. Voices get a little extra space by lowering the background mix four decibels.

Run `node artwork/shores.mjs` for the four new themes and the night ambience. Both score scripts share [instruments](../../artwork/instruments.mjs). Only cove, rain and moonbay loop. Other tracks advance on the player's end signal. The [mixer test](sound_test.gd) seeks to the end of each recording and checks the next track.

## Voices

**Decision · 2026-12-16.** Use short original English lines for the village roles and five named campaign parts. **Decision · 2026-12-20.** A single older male voice reads the whole script in a restrained low register across communities. Keep character and job labels so the player can trace each remark. Keep them about the job or discovery. Avoid tying a particular accent to a culture. The [cast](../../artwork/cast.mjs) provides lines and casting. The [voice generator](../../artwork/voices.mjs) produces both captions and mono 24 kHz WAVs. Runtime playback never calls a speech service.

**Decision · 2026-12-17.** Give the five letters and their replies ten short spoken lines. The speaker of each pair is the same. Use the same level, mute and caption controls as the rest of the cast. Trigger the opening on embarkation and a reply once on the final tick. A resumed game or a reopened letter keeps the recorded result without repeating that greeting.

**Decision · 2026-12-17.** Let the lead [worker](../interface/workforce.gd) greet the player when the crew panel opens. The voice follows the post across the walk, the shift, a wait for materials or the trip home. Give the worker's name in a personal greeting, their trade in a workshop close-up and the original speaker in an island report. Skip the greeting during another line or a report. An unassigned post is silent. A resident can greet the player on the way to collect a tool, on the way to the site, during work or on the way home. Leave a paused workplace quiet. Check the [replies](greetings_test.gd) across every role. Workplaces may share voices.

[Narrator](narrator.gd) plays a single voice. Limit incidental lines to one after six quiet seconds and the same incidental event to once every 38 seconds. A deliberate close-up is allowed to speak sooner. Store at most one important report behind an active voice. A finale can take that place. Display optional speaker and text captions independently. Lower background levels during speech. Discard lines on island change. Test [voice handling](voice_test.gd) and [the controls](../interface/audio_test.gd) in isolation.

The private build uses Kokoro-82M v1.0 at full precision. **Decision · 2026-12-20.** Use `bm_george` at 1.03 and lower the register by playing the original 24 kHz samples at 22.05 kHz before mastering. Keep final reports within the voice queue’s duration budget. Only recreating the clips requires the optional local model. From the repository root, install the pinned tool into the ignored tools folder, then render. The first run downloads weights. The dialogue is synthesized on the Mac.

```sh
npm install --prefix .tools/voice --no-audit --no-fund --ignore-scripts --save-exact kokoro-js@1.2.1
node artwork/voices.mjs
scripts/import
node artwork/voices.mjs --check
```

Pass one or more scene names to render specific retakes. The offline check compares the generated table with the cast and checks duration, sample layout, peaks and RMS. Review the spoken result separately after a change.

## Work and travel

**Decision · 2026-12-17.** Sound the Hall bell on the first full swing four ticks into each dusk or dawn. Skip the initial landing. Leave this bronze tone in the same mix as outdoor work. Keep it separate from notification sounds so the camera controls its audibility. The [signal test](../view/signals_test.gd) checks skipped ticks, distance and reloading the swing.

**Decision · 2026-12-16.** Use positional mono samples from [work-sounds.mjs](../../artwork/work-sounds.mjs) for events around the camera. [Work](work.gd) follows each active recipe and harvest clock, delivery, sailing and battle round. A short gap between background sounds, individual limits and a preference for a selected workshop keep a busy village intelligible. Muting effects stops these sources immediately. Paused jobs never trigger new sounds. Harvest jobs have sounds for digging wet clay, turning the wheel, clinking pottery, scraping crystals, filling a pail, stirring curds, plucking an apple, running the screw press and cooking over a flame.

**Decision · 2026-12-17.** Match the scratch of a pen, the cord, the handover and the turn of a wheel to the four actions at the exchange. Coordinate the breath and glass chime with the hot bulb and framed pane. Use hollow hoop taps at the cooperage, loose grains against the sand sieve and a thread pull for the leather collar. At the merchant's counter use pen strokes, a payment and the thud of a stamp. Check sound marks for all job types against the corresponding recipe duration. Allow the same material sounds to recur across trades.

Rebuild the library with `node artwork/work-sounds.mjs` and `scripts/import`. [Check art](../../scripts/check-art) compares these WAVs byte for byte. [Activity tests](work_test.gd) exercise working and idle sites, offscreen culling and live mute. Stop, clear and detach the streams on normal exit, allowing the mixer to complete its next buffer.

[Check the mix](../../scripts/check-mix) with a 35-second in-engine recording. Sample separate speech, effects and music, then all channels at maximum and a fully muted interval. Listen through Lantern Nights, a greeting from each host, the last phrase and the first benefit. Check for signal, stereo, clipping and silence. Quit normally with a live voice and effect. The [scene](../tests/mix.gd) uses no player preferences or saves. The recording is local to `logs/mix.wav`.

**Decision · 2026-12-16.** Use a passing hoofbeat for the caravan and a jingle when the merchant hands over the payment. During a match, hear boots, rope and applause. Battles retain the sound of shields. [Visit checks](visits_test.gd) cross event boundaries by up to seven ticks and require one payment per trade and a separate sound for each round. When following a party favour its sounds over incidental traffic. Keep ordinary volume and repetition limits.

**Decision · 2026-12-17.** Track planting and timber work at the plot. Hear two shovel strokes, earth raked back over the roots and water poured when the sapling is in. The [planting walkthrough](../view/planting_test.gd) checks the sequence for a meadow and a stump across all four communities.

**Decision · 2026-12-17.** Time two quiet footfalls on leaf litter to the tracking phase. Place the sound of the bush and departing birds at the actual grazing spot. Cloth moves as the hunter wraps the parcel. The final tap sounds at the hut.

**Decision · 2026-12-17.** At a building site, cue earth moving at the impact of each shovel stroke. Leave the walks between cuts quiet. Sound the loaded winch once at the start of the upward turn. Let the pawl accelerate slightly with the rope. Its quiet creak and clicks take precedence over another construction sound on the same tick. The two carpenters have distinct heads and impact times. Hold their tools between swings. While carrying a wall, replace both hammers with the sound of timbers straining and the sill settling in place. The [sound check](work_test.gd) follows each [lift](../core/assembly.gd) over the complete set of designs.

**Decision · 2026-12-17.** Time the sound of each cut from the [woodland swing](../core/woodland.gd). Use the same point in the swing for the visible chips and the first split in a group of branches. The [felling test](../view/felling_test.gd) checks each strike on both sides of the tree and the silence immediately beforehand.

## Music and work at the fair

**Decision · 2026-12-20.** Play the invited shore’s tune when its hosts open a fair. The [dance player](dance.gd) follows the musician’s 20 seconds of work. Use an original 16-bar arrangement at 96 beats per minute for each of three 40-second verses at normal speed. Repeat at the written cadence to keep the notes and instruments natural on the slower clock. At 2× play eight bars, at higher playtest speeds use a four-bar closing phrase scored for the available time. Preserve pitch. Seek to the current fraction when changing speed, returning to the site, unmuting or resuming a save. Quiet the island score near the pavilion and blend it back in at the edge of the screen. Return to the ordinary score while reading or paused. Respect Music and the four-decibel speech reduction. The cup, plates, applause and workplace sounds follow Effects. Voices and captions have independent switches.

Run `node artwork/fair-dances.mjs` and `scripts/import`. The [dance score](../../artwork/fair-dances.mjs) uses two plucked delay lines, a hollow body, room reflections, brushed percussion and a reed response. Keep all 24 MP3s non-looping. Check with [dance_test.gd](dance_test.gd) and the [recorded scene](../tests/mix.gd).

**Decision · 2026-12-17.** Add a spoken line for each of the 21 new jobs and a separate report for each first-time fair benefit. **Decision · 2026-12-18.** Later fairs bring iron to the pavilion and use the shared thank-you line. Reserve the lighthouse reports for charter progress. In the workshops, cue each tool on contact. When one display frame spans both a repeating beat and a paper mould lifting, give the mould priority. Check the [trade contacts](work_test.gd) at normal and accelerated speed.

**Decision · 2026-12-17.** Give the pastry knife a short sound of skin splitting and steel meeting a board. Trigger four strokes at the low points of the [baker’s knife](../../artwork/festival.mjs). Only a real felling job can call out a timber warning. Verify both jobs through the [close-up mixer](work_test.gd), including the intervals between contacts.

**Decision · 2026-12-17.** Place the four granite strikes at the working face and the sound of the returning crane at its measured pulley. The [quarry check](../view/quarry_test.gd) covers the position and timing of both, including a reflected yard. The building still owns the sounds, so a close-up can bring its work to the front of the mix.

**Decision · 2026-12-17.** Place the peel sounds in the actual oven and each splash at the trough of its well. Tie three pours to nine seconds of production. The loom’s seven beats, the millstone and the two loaves use the same production clock as their crew. [Exercise](../view/fitted_test.gd) normal batches with real workers, including the reflected positions of the oven and trough.

**Decision · 2026-12-17.** At the quay and shipyard, let the [sling](../core/loading.gd) trigger the winch as the load clears the cart and sound the correct timber, canvas or chest as it lands. Give a landing priority over a simultaneous hammer blow. Locate the saw and hammer at the carpenter’s cut and the shipwright’s peg. Locate the sail sound at the mast. The [shipyard](../view/boatworks_test.gd) and [trading quay](../view/loading_test.gd) check sounds during actual production.

**Decision · 2026-12-18.** Play the bowstring from the trainee’s position and the straw thump from the actual ring on the wall. Use the same [contact frames](../../artwork/drill.mjs) for six arrows in a bow class or seven practice shield strikes in a sword class in every community. Reflect these points with the yard. Check the [sounds](work_test.gd) and [visible drill](../view/drill_test.gd) against the shared clock.

**Decision · 2026-12-17.** Each [yard](../../artwork/aprons.mjs) can record sound positions relative to its working equipment. Rotate the sources with the tools. In the brewery the water and bubbles come from the kettle, the mugs from the tap. In the tannery the splash belongs to the tub and the scrape to the drying rack. [Compare each contact](../view/fitted_test.gd) in all four orientations.

**Decision · 2026-12-17.** Give the apiary a brief wing sound while the smoker is out. Keep it quiet beneath speech and play it once per working batch. Move the sound of filling the first pot to the second when the beekeeper moves the comb. Keep the [two pots](../view/fitted_test.gd) in step with each batch.

**Decision · 2026-12-17.** Sound the market blind, pen, stamp and handover where the seller and clerk use them. Let the listener hear the inn tap, a tray set down, honey dripping or the cook stirring a meal, then a toast. The [inn](../view/taproom_test.gd) and [market](../view/merchants_test.gd) check the timing and position of each cue on all four shores.

**Decision · 2026-12-17.** [Record tool contacts](../../artwork/yard.mjs) as positions in each piece’s animation. Repeat across the batch and round to the nearest work frame. Use the actual hearth of each ironmonger. Follow the curer down the hooks, the saddler from the first collar to the second, and the two carpenters to each landing place. [Verify](../view/fitted_test.gd) the number and order of calls on top of the output counts.

**Decision · 2026-12-17.** Match the working sounds to the rake, mine bucket, anvil, sluice, coin die and glass bench. Use the aperture and hand positions of the current building. A [paused batch](../view/metal_test.gd) makes no further working sounds, even with a hot furnace visible.
**Decision · 2026-12-18.** Share one bow release and one shield contact across a round with paired arms. Do not replay a separate shield cue when the score changes. [Check the sequence](visits_test.gd) even when several game ticks pass between frames.

**Decision · 2026-12-18.** Give the scouting tower and six new trades original [greetings](../../artwork/cast.mjs). Mark the contacts in the [work animation](../../artwork/armoury.mjs). A shot of steam follows the sword going into the trough, a mallet secures a sole, and a completed rack stays quiet. Keep the audible sources on the same reflected bench as the drawing. Check [both products and sound](../view/armoury_test.gd) in every orientation.

**Decision · 2026-12-18.** A delivery note changes hands at the exchange, market and trading house. Play the paper cue at the counter as well as on caravan handover. The returning fair steward names the iron brought by the visitors. [Check all 263 captions](../../artwork/voices.mjs) against the spoken lines.

**Decision · 2026-12-18.** Give the eight civic buildings individual greetings even though their benefits require no production cycle. Use the existing local cast and matching subtitles. The [voice check](voice_test.gd) visits every building and verifies that a suspended workplace stays silent.

**Decision · 2026-12-18.** The fair music and work mix use the active [camera bearing](../view/lens.gd). A forge appearing to the left after a turn also sounds to the left.
