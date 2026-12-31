# STATE.md — Typecast

**Last Updated:** 2026-12-31
**Active Milestone:** Milestone 1 ("Showstopper Slice") — PR #2 tactile keyboard deck & live diegetic main menu complete (pending Oppo A60 tactile/audio test)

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
- **Milestone 1 — PR #2 (pending Oppo A60 tactile/audio test):**
  - **Visual polish fixes:** Increased `KeyboardDeck` inner horizontal margin to `14` px (`TrayRow1` keys `28x39`, total `307` px inside `312` px inner / `340` px tray width; `11.5` px clear of inner woodcut rule), bumped `SPACE` bar to `216x44` with `Silkscreen` size `16` and `bottom_lip_height = 5`, bumped composing-stick lead-type blocks to `36x40` with `Silkscreen` size `16`, and bumped `PLAY`..`QUIT` badges to `min 60x30` with balanced `StyleBoxEmpty_badge` padding.
  - **Settings persistence (`scripts/settings_store.gd`):** `ConfigFile` load/save at `user://settings.cfg` (`sfx_volume`, `haptics_enabled`, `screen_shake_enabled`, `beat_offset_ms`) with strict validation and graceful fallback on missing/corrupt files.
  - **Pre-baked procedural audio pool (`scripts/sound_forge.gd`):** Synthesizes 6 signed 16-bit mono PCM `AudioStreamWAV` streams (`22050` Hz) once in `_ready()` (`click_type`, `space_thock`, `seal_chord`, `backspace_tick`, `dull_tink`, `ui_confirm`) played through an 8-voice `AudioStreamPlayer` pool with ascending word pitch steps and ±4% organic jitter.
  - **Tactile controls & upgraded keycaps (`scripts/carved_block.gd`, `scripts/woodcut_slider.gd`):** Added `press_drop_px`, `rim_flash`, `pulse_glow`, and deferred child rest-Y tracking to `CarvedBlock`; added custom 1-bit cold-stark `WoodcutSlider` supporting multi-touch, drag, and desktop mouse clicks.
  - **Reusable unified keyboard deck (`scenes/keyboard_deck.tscn`, `scripts/keyboard_deck.gd`):** Single input surface (`MOUSE_FILTER_STOP`, all children `MOUSE_FILTER_IGNORE`) routing Android `InputEventScreenTouch` press-down (`event.index` multi-touch), desktop `InputEventMouseButton` (ignoring `device < 0` emulated duplicates), and physical/Bluetooth `InputEventKey` through `press_key_slot(slot_id)`. Includes `3` px press drop, collapsed pedestal lip, `#DCE6E0` rim flash, adjacent-row neighbor dip, springy recoil, 6-node `CPUParticles2D` spark pool, and `22` ms throttled mobile-guarded haptics (`OS.has_feature("mobile")`).
  - **Live diegetic main menu (`scenes/main.tscn`, `scripts/main.gd`):** Empty composing stick with blinking cursor and initial `PLAY`/`P` pulse, dynamic block-slam typing (`1.35 -> 1.0`, horizontal desk jitter), `2`-frame micro-hitstop (`0.03` s) on `SPACE`, live `PLAY` stub (`TRIAL ARENA — PR #3 NEXT`), `LOAD` no-save flash, `DIAL` settings panel, `TOME` grimoire & font credits (`Jacquard 12` & `Silkscreen` — SIL OFL 1.1), `QUIT`, direct badge tap fallback, `BACK`+`SPACE`/`<-`/`ESC` overlay return, and `_notification` interrupt handling.
  - **Static verification (`tools/static_check.py`):** Added function-local `OS.has_feature("mobile")` guard warning check for `Input.vibrate_handheld` and `DisplayServer.get_display_safe_area`; clean pass (`0` errors, `0` warnings).

## Next Step (Milestone 1 — PR #3)
- Build **Milestone 1 — PR #3**: playable 90s Trial Arena (`data/words.json`, composing stick target word, `SPACE` beat window, wax seal score payout, and `Frostbite` ice shatter).

## Known Issues / Notes
- PR #2 awaits runtime visual, multi-touch rollover, audio synthesis, and haptic testing in Godot `4.8.stable` on Oppo A60 (and PC keyboard/mouse check).
- Confirm Row 1 (`Q`..`P`), `SPACE` bar, composing-stick blocks (up to 6 letters), and `DIAL`/`TOME`/`ArenaStub` panels render crisply with no horizontal/vertical clipping on portrait ~20:9 displays.
