# Alderwake

A private macOS settlement game about making a small coastal community thrive.

Double-click [Play Alderwake.command](Play%20Alderwake.command) or open `dist/Alderwake.app`. The app runs offline. Click **First planks**, then a green dot on the meadow to place a sawmill. Press **?** for help or Escape for the island menu. Saves live in `~/Library/Application Support/Alderwake/saves`.

See [the documentation index](DOCS_INDEX.md) for the product, architecture and decisions.

## Develop on Mac

Run `scripts/setup` once to install Godot 4.5.1 and its Mac export template into `.tools`. The setup downloads about 1.5 GB. Use `scripts/engine --headless --import` after fetching new assets, `scripts/engine` to run from source and `scripts/package` to build and verify a local ad hoc signed `dist/Alderwake.app`. Nothing is published.
Run `scripts/test` for headless scenarios. `scripts/profile` samples 180 rendered frames per case after warm-up at 1440 × 900. `scripts/profile window` uses the fitted launch window on this display. `scripts/shot village` renders an isolated 1440 × 900 game frame into `logs/village.png`.
**New island** in the menu offers a guided village, a bare shore or a race against Gullhaven. The race is optional. Visit the other island to watch its own workers move goods and complete orders.
