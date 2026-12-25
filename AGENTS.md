# Working on Romani ite domum

Read [SPEC.md](SPEC.md) and [DESIGN.md](DESIGN.md), then the corresponding files at every level down to the code you touch. [DOCS_INDEX.md](DOCS_INDEX.md) helps navigate. Read local AGENTS files where present.

- Follow the root constraints. A local spec refines its parent. If the code and spec disagree, trace the behavior and determine which needs correction. Document changes in intent in the parent spec before refining them locally.
- Keep gameplay rules and vocabulary in the nearest SPEC. Keep runtime ownership, algorithms and recovery in DESIGN. Record a dated decision, why it was chosen and its trade-off in the owning document. Replace stale guidance when changing a decision. Git preserves earlier versions.
- Mark unsettled claims as **Assumption**, **Open question** or **Dependency** where that helps. Include the verification needed or the owner of the decision. Link important contracts to the tests that enforce them.
- Promote shared constraints to the root. Use Mermaid for diagrams. Temporary plans in `docs/specs/<change>/` may hold requirements, design and tasks. Consolidate lasting knowledge before closing a change.
- Keep the simulation independent of the scene tree and rendering. Test changes with deterministic scenarios, including failure paths. Inspect a frame from the actual game when modifying visuals. Use isolated saves during verification.
- Review affected spec chains and launcher instructions before finishing. Run `scripts/check-specs` for navigation and `scripts/test` for behavior. Use `scripts/package` to verify a changed Mac app. Check what must change, be created, move or be removed. Include the validation performed and any gaps in the handoff.
- Prefer small, meaningful local commits. Keep play data, build products, local tools and temporary captures out of Git. The project is public on GitHub since 2026-12-25; push `main` and its preview tags after every finished, tested step (owner, 2026-12-25). Never force a push, never push other local branches or `refs/backup`, and never commit private details, keys or work addresses.
