# Local saves — Spec

Store the complete island and camera on this Mac. An autosave, three manual slots and a previous-island checkpoint are independent. If the current copy is unreadable, a valid backup may be loaded with an explicit recovery notice. Never use player slots for automated verification.

**Decision · 2026-12-16.** Save journeys in progress, resident assignments and inventory. Resuming a voyage should not change who has a consignment or require simulating time spent outside the game.

Keep island size, natural resources and starting supplies with the settlement, including the opponent. Earlier saves use Medium, Balanced, Standard. Preserve the land, planting, wildlife, construction and stock that have already changed during play.

## Session lifecycle

The player resumes the autosave at normal speed. Save every minute of real play outside modal pages, on Cmd+S or F5, and when quitting. A failed quit save restores hidden controls and offers an explicit exit without saving. If neither automatic copy is readable at startup, protect both by disabling automatic writes for the session.

Starting over preserves the current island in the previous slot first. Require confirmation to replace that slot, overwrite a manual save, or load a checkpoint. Only activate a loaded island after validation.
