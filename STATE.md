# STATE.md — Typecast

**Last Updated:** 2026-12-31
**Active Milestone:** Setup complete -> Starting Milestone 1 ("Showstopper Slice")

## Completed
- GitHub repo created (with README), `.gitignore`, `docs/GDD.md`, `AGENTS.md`, and `STATE.md` committed to `main`.
- Termux, Git, GitHub CLI (`brightsobright`), and repo clone set up at `~/storage/shared/Documents/typecast`.
- Starter `project.godot` created and imported into Godot `4.8.stable` (`360x640`, `Portrait`, `viewport`/`expand`, `Nearest`, `import/use_multiple_threads=false`, `gl_compatibility`).
- Repo linked in Google Antigravity.
- **Milestone 1 — PR #1 (pending Oppo A60 runtime test):**
  - Folder layout created (`scenes/`, `scripts/`, `theme/`, `data/.gitkeep`, `tools/`).
  - Python 3 stdlib static verification script added (`tools/static_check.py`).
  - Custom cold-stark woodcut Theme created (`theme/typecast_theme.tres`, zero default grey UI, font slot TODO comments).
  - Procedural `gl_compatibility`-safe double-ruled woodcut panel script added (`scripts/woodcut_panel.gd`).
  - Carved 3-zone portrait boot screen added (`scenes/main.tscn` + `scripts/main.gd`) with mobile safe-area framing, desktop 360px portrait centering, drifting `CPUParticles2D` bone-dust motes, gentle candle-flicker tween, and `_notification` pause stub.
  - `project.godot` updated with `run/main_scene="res://scenes/main.tscn"`.

## Next Step (Fonts + Milestone 1 — PR #2)
- Add 2 crisp `.ttf` fonts (gothic/woodcut display font + monospaced pixel serif/sans font) and slot them into `theme/typecast_theme.tres`.
- Start **Milestone 1 — PR #2**: unified multi-touch/keyboard/mouse carved keycap deck (`press_key_slot(slot_id)`), tactile recoil & neighboring-key dip, pre-baked `.wav` audio pool, and throttled mobile-guarded haptics.

## Known Issues / Notes
- PR #1 passed `python3 tools/static_check.py` and awaits first runtime test in Godot `4.8.stable` on Oppo A60.
