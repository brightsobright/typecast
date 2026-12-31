# STATE.md — Typecast

**Last Updated:** 2026-12-31
**Active Milestone:** Milestone 2 ("Full Offline v1.0 Loop") — Complete on branch `feat/m2-offline-v1-loop` (pending Oppo A60 & PC playtest + PR review)

## Completed
- GitHub repo created (with README), `.gitignore`, `docs/GDD.md`, `AGENTS.md`, and `STATE.md` committed to `main`.
- Termux, Git, GitHub CLI (`brightsobright`), and repo clone set up at `~/storage/shared/Documents/typecast`.
- Starter `project.godot` created and imported into Godot `4.8.stable` (`360x640`, `Portrait`, `viewport`/`expand`, `Nearest`, `import/use_multiple_threads=false`, `gl_compatibility`).
- **Milestone 1 (merged to `main`):**
  - **PR #1:** Folder layout, `tools/static_check.py`, initial cold-stark Theme, carved boot screen.
  - **PR #1.5:** Wired `Jacquard12-Regular.ttf` and `Silkscreen-Regular.ttf`, `scripts/woodcut_art.gd`, `scripts/woodcut_panel.gd`, `scripts/carved_block.gd`.
  - **PR #2:** Reusable `KeyboardDeck`, `scripts/settings_store.gd`, `scripts/sound_forge.gd`, `scripts/woodcut_slider.gd`, live diegetic menu (`PLAY`, `LOAD`, `DIAL`, `TOME`, `QUIT`).
  - **PR #3:** Curated `data/words.json`, `Rime Imp` bust, `ScoreEngine`, `Frostbite` shatter, `BeatPulseBar`, playable 90s `TrialArena`.
- **Milestone 2 — Full Offline v1.0 Loop (`feat/m2-offline-v1-loop`, 6 staged commits):**
  - **Stage 1 (`044e718`):** Upgraded `tools/static_check.py` (risky `:=` checks for `JSON.parse_string`/`load`/`instantiate`, `project.godot` invariant check, bare private-method call check, `boss_8_9` rule); fixed `_apply_child_drop_offset` typo in `scripts/carved_block.gd`; expanded `data/words.json` to `200` unique medieval/woodcut words across 5 buckets (`short_3_4`: 46, `mid_5`: 48, `long_6_7`: 44, `rare_rune`: 34, `boss_8_9`: 28); added `scripts/palette_manager.gd`, `scripts/run_state.gd` (3 isolated RNG streams + decimal-String 64-bit JSON save/load at `user://save_run.json`), and `scripts/records_store.gd` (Top 10 telemetry at `user://records.json` with legacy `user://local_best.cfg` migration).
  - **Stage 2 (`6e2454e`):** Added `scripts/upgrade_catalog.gd` (exact 8 locked v1.0 upgrades: *Siege Mallet*, *Hoarfrost Spill*, *Domino Stamp*, *Blotting Stone*, *Tethered Twin*, *Oath Key*, *Babel's Favor*, *Spill the Ink*); upgraded `scripts/score_engine.gd` to fixed-point `mult_x100` integer math with overflow guards; expanded `scripts/woodcut_art.gd` with `Baffle Jester` (`48x40`), `Warden of Wax` (`48x40`), `Arch-Lector of Babel` (`60x44`), and `create_enemy_bust`; expanded `scripts/sound_forge.gd` voice pool to `12` with 8 new pre-baked 16-bit mono PCM WAV SFX (`beat_streak_layer`, `spell_cast`, `babel_horn`, `thorn_sting`, `enemy_hit`, `forge_anvil`, `victory_chord`, `defeat_toll`).
  - **Stage 3 (`cb572b5`):** Upgraded `scripts/carved_block.gd` (`palette_round`, `thorn_active`, `thorn_flash`, `brand_active`, `blotted_mode`, `gild_active`, `spell_ghost_mode`) and `scripts/keyboard_deck.gd` (positional 26-key `Babel` scramble separated by `slot_id` vs logical letter, max 1 curse/keycap, `Forbidden Thorn`, `Key Brands` corner dots, neighbor ripple wave, `reset_all_visuals()`).
  - **Stage 4 (`348a538`):** Added reusable 1-bit `scripts/woodcut_meter.gd` and untimed `scenes/forge_screen.tscn` + `scripts/forge_screen.gd` (single-tap card selection, desktop `1`/`2`/`3` keys, `+20 HP` heal on entry, persistent offers for `LOAD` fidelity, `<-` and `BACK + SPACE` exit).
  - **Stage 5 (`083d2ab`):** Added `scripts/spell_system.gd` (`THAW`, `MEND`, `GILD`, anti-collision, Word-Boundary Smart Branching); upgraded `scenes/trial_arena.tscn` and `scripts/trial_arena.gd` with full `3×90s + 120s Boss` loop, dual pressure (`Enemy HP` quota + `Attack Fuse` + `100 HP` Vitality), `Overkill Time` + `NEXT ->` button, 3 curses under global/keycap caps (Sattolo 26-key `Babel`, `Frostbite`, `Forbidden Thorn`), all 8 upgrades, palette evolution, dynamic `8–9` letter slot sizing, spell charge readout, `Pause`/`Resume` Babel safety, and `RecordsStore` end telemetry.
  - **Stage 6 (this commit):** Integrated `ForgeScreen` into `scenes/main.tscn` & `scripts/main.gd`, added `GRIMOIRE`/`RECORDS` tabs in `TomePanel`, live `LOAD`/resume badge & handler (`FORGE` and mid-round `ROUND`), strict single-consumer `_route_deck_input_to()`, per-round `DustMotes`/`CandleVignette` palette evolution, `active_run_state` sync after `RETRY`, `Blotting Stone` end-of-word guard, `Tethered Twin` key leap, spell charge/GILD HUD line, and Overkill/urgent timer coloring.

## Verification
- `python3 tools/static_check.py`: **24 file(s)** scanned (`18 .gd`, `4 .tscn`, `1 .tres`, `1 project.godot`, `data/words.json`: `200` word(s)) — **0 error(s), 0 warning(s), RESULT: PASS**.
- Deep M2 scratch audit verified: untouched `assets/fonts/` and `project.godot`, zero `.godot/`/`.nomedia` tracked, safe `mouse_filter` on passive nodes, all 8 upgrades / 3 spells / 3 curses / v1.0 scope lock intact, cross-scene signals match declarations, 64-bit decimal-string JSON encoding verified, 17 unique `class_name` declarations.
- Font glyph cmap check confirmed `·`, `—`, and `×` exist in both `Jacquard12-Regular.ttf` and `Silkscreen-Regular.ttf` (zero missing glyphs in UI strings).

## Next Step (Milestone 3 — After Playtest & PR Merge)
- Playtest Milestone 2 end-to-end on Oppo A60 (touch rollover, `Babel` positional clarity, `Forbidden Thorn` readability, `ForgeScreen` tap ergonomics, `LOAD` save/resume across app pause/relaunch, `TOME` Top 10 Records, `60x44` Boss bust fit, `8–9` char words inside composing trough, audio mix).
- Confirm PC desktop keyboard/mouse playtest (positional `Babel` key mapping, `1`/`2`/`3` Forge keys, `Escape` pause/back, `16:9` desk framing).
- Begin **Milestone 3 ("Competition & Release Prep")** only after v1.0 offline loop feels great: `Novice`/`Scribe`/`Iron` modes, Daily Seed, PB Ghost Caret, optional Talo online boards, desktop framing polish, exports.

## Known Issues / Notes
- `tools/static_check.py` is run without headless Godot inside Antigravity; verify script parsing, layout heights, and runtime feel in Godot `4.8.stable` on Oppo A60 / PC during PR review.
