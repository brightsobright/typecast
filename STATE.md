# STATE.md — Typecast

**Last Updated:** 2026-12-31
**Active Milestone:** Milestone 1 ("Showstopper Slice") — PR #3 playable 90s Trial Arena complete (pending Oppo A60 Day-1 Toy gate playtest)

## Completed
- GitHub repo created (with README), `.gitignore`, `docs/GDD.md`, `AGENTS.md`, and `STATE.md` committed to `main`.
- Termux, Git, GitHub CLI (`brightsobright`), and repo clone set up at `~/storage/shared/Documents/typecast`.
- Starter `project.godot` created and imported into Godot `4.8.stable` (`360x640`, `Portrait`, `viewport`/`expand`, `Nearest`, `import/use_multiple_threads=false`, `gl_compatibility`).
- Repo linked in Google Antigravity.
- **Milestone 1 — PR #1 (merged):**
  - Folder layout created (`scenes/`, `scripts/`, `theme/`, `data/.gitkeep`, `tools/`).
  - Python 3 stdlib static verification script added (`tools/static_check.py`).
  - Initial cold-stark woodcut Theme (`theme/typecast_theme.tres`), `scripts/woodcut_panel.gd`, carved 3-zone boot screen (`scenes/main.tscn` + `scripts/main.gd`), and `run/main_scene="res://scenes/main.tscn"`.
- Pixel fonts added to `assets/fonts/` (`Jacquard12-Regular.ttf`, `Silkscreen-Regular.ttf`, OFL licenses, crisp `.import` files).
- **Milestone 1 — PR #1.5 (merged — 1-Bit Woodcut Visual Overhaul):**
  - Wired real pixel fonts into `theme/typecast_theme.tres` (`Silkscreen-Regular.ttf` default size `8`, `Jacquard12-Regular.ttf` `DisplayTitle` variation size `36`) and heavy 0px-radius carved woodcut slabs strictly in the Round 1 cold-stark palette.
  - Added deterministic procedural 1-bit texture generator `scripts/woodcut_art.gd` (`Image` + `ImageTexture`, `Nearest`), upgraded `scripts/woodcut_panel.gd`, and added `scripts/carved_block.gd`.
- **Milestone 1 — PR #2 (merged — Tactile Keyboard Deck & Live Menu):**
  - Polished `KeyboardDeck` spacing (`TrayRow1` keys `28x39`, `SPACE` `216x44`, composing-stick blocks `36x40`, menu badges `min 60x30`).
  - Added `scripts/settings_store.gd` (`user://settings.cfg`), `scripts/sound_forge.gd` (pre-baked 16-bit mono PCM WAV pool), `scripts/woodcut_slider.gd`, `scenes/keyboard_deck.tscn`, `scripts/keyboard_deck.gd`, and live diegetic main menu (`PLAY`, `LOAD`, `DIAL`, `TOME`, `QUIT`).
- **Milestone 1 — PR #3 (pending Oppo A60 Day-1 Toy gate playtest):**
  - **Curated offline word pool (`data/words.json`):** `144` unique ASCII-only uppercase medieval fantasy / letterpress words across `short_3_4` (`40`), `mid_5` (`40`), `long_6_7` (`36`), and `rare_rune` (`28`), with fallback arrays in GDScript.
  - **Procedural 1-bit Rime Imp bust (`scripts/woodcut_art.gd`):** Deterministic `48x40` nearest-neighbor gargoyle portrait (`create_rime_imp_bust`, normal & inverted hit-flash variants) strictly in Round 1 colors.
  - **New pre-baked audio (`scripts/sound_forge.gd`):** Expanded voice pool to `10` and added `ice_clink`, `ice_crack`, `ice_shatter`, `beat_tick`, `cascade_ping`, `typo_scrape`, and `round_end` (`AudioStreamWAV`, 16-bit signed mono PCM).
  - **Deterministic scoring engine (`scripts/score_engine.gd`):** `word_score = (letter_ink + flat_ink) * (combo + cadence) * mult` with integer math, `HIGH RUNE x2`, shatter/on-beat bonuses, `format_compact`, and `format_commas`.
  - **Frostbite keycap visuals & hooks (`scripts/carved_block.gd`, `scripts/keyboard_deck.gd`):** Inverted icy `#DCE6E0` rim, diagonal pixel fractures, `1`–`3` top-right crack-pip notches, hollow frame mode, horizontal rattle jitter, vertical leap pop, `CPUParticles2D` ice shard bursts, `pulse_space_hint`, `play_key_leap`, and `get_last_input_type()`.
  - **Playable 90-second Trial Arena (`scripts/beat_pulse_bar.gd`, `scenes/trial_arena.tscn`, `scripts/trial_arena.gd`):** Top status plaque (`01:30` sandglass, Rime Imp bob/recoil/flash, score/streak/WPM/ACC, `<-` exit, `100 BPM` `BeatPulseBar`), `7`-slot composing stick trough (`40x44` blocks, `4` px gap, `334` px total inside `340` px column), non-blocking Balatro-style score cascade, Frostbite spawn curve (Word 3 guaranteed 2-layer ice), pause interrupt safety (`PAUSED` card with `RESUME`/`GO`/`<- TITLE`), and 90s finish summary with `user://local_best.cfg` PB persistence and `0.45` s grace before `PLAY`/`BACK`/`RETRY`/`TITLE`.
  - **Main menu handoff (`scenes/main.tscn`, `scripts/main.gd`):** Replaced `ArenaStubPanel` with `TrialArena`, gated `KeyboardDeck.key_pressed` exclusively between menu and arena, wired `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT` / `WM_GO_BACK_REQUEST` / `KEY_ESCAPE`.
  - **Static verification (`tools/static_check.py`):** Added `data/words.json` schema, bucket length, uppercase ASCII, rare-rune, and global uniqueness validation.

## Next Step (Milestone 2)
- Build **Milestone 2 ("Full Offline v1.0 Loop")**: `3× 90s + 2:00 Boss` loop, HP/attack fuse, Overkill Time, Forge upgrade break screen, 3 spells (`THAW`/`MEND`/`GILD`) with Smart Branching, seeded `Babel` 26-key scramble, `Forbidden Thorn`, 8 upgrades, palette evolution (Crimson Wax / Relic Gold), `LOAD` save/resume (`user://save_run.json`), and local Top 10 + telemetry.

## Known Issues / Notes
- PR #3 awaits Oppo A60 Day-1 Toy gate playtest (touch rollover, `Frostbite` shatter readability, 100 BPM `SPACE` beat feel, audio mix, and `7`-letter composing-stick fit) plus PC keyboard/mouse check.
- Confirm Round 1 cold-stark visual alignment across `StatusPlaque`, `BeatPulseBar`, `ComposingTrough`, `PauseCard`, and `SummaryCard` on portrait ~20:9 displays.
