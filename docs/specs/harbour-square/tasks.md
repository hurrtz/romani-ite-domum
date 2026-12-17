# Streets around the Harbour Hall

The owner’s [island fair](../island-fair/tasks.md) playtest on 17 December informs the [settlement rules](../../../SPEC.md). Leave the current preview, its saves and the townspeople’s appearance alone.

- [x] Replace crowd reactions with steady paths. Check the same trips in isolation and in heavy traffic, including corners, mules and long loads.
- [x] Put parcels straight into fixed flag places. Keep them there until pickup. Check singles, heavy teams, panniers, quick transfers, eight places, direct deliveries and saves.
- [x] Hide visitors inside the right doorway before they come back out. Keep indoor people assigned, tracked and safe through a reload.
- [x] Give sentries and people waiting outdoors distinct pauses and natural strides.
- [x] Increase first-sentry radii to 5.2, 6.4, 7.6 and 8.8 plots. Check previews, Council advice, maps, existing saves and the extra half plot per guard.
- [x] Enlarge and refine all four Harbour Halls. Check the entrance, adjacent streets, stock, other buildings, night light and winter.
- [x] Play the changes in an isolated signed Mac build, record the result and consolidate the decisions into the owning specs.

The six playtest changes shipped in `preview-0.16.91` and `playtest-0.17.0`. All 679,728 frame samples in the [stride check](../../../game/view/stride_test.gd) stayed below 4.2 world pixels per step. At a junction, silhouettes can briefly overlap. The [traffic check](../../../game/view/lanes_test.gd) verifies the same feet positions with and without a crowd. The [rack check](../../../game/view/rack_test.gd) exercises two different shelf positions on a single mule and reloads during both transfers.

See the [local 0.17 verification](../island-fair/tasks.md#mac-playtest--2026-12-17) for the playthrough, Mac export, [tour](../../../scripts/tour) and remaining owner feedback.
