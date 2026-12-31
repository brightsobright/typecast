# STATE.md — Typecast

**Last Updated:** 2026-12-31
**Active Milestone:** Milestone 1 ("Showstopper Slice") — PR #1.5 visual overhaul complete (pending Oppo A60 screenshot check)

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
- **Milestone 1 — PR #1.5 (1-Bit Woodcut Visual Overhaul — pending Oppo A60 runtime screenshot check):**
  - Wired real pixel fonts into `theme/typecast_theme.tres` (`Silkscreen-Regular.ttf` default size `8`, `Jacquard12-Regular.ttf` `DisplayTitle` variation size `36`) and upgraded `StyleBoxFlat` borders to heavy 0px-radius carved woodcut slabs strictly in the Round 1 cold-stark palette.
  - Added deterministic procedural 1-bit texture generator `scripts/woodcut_art.gd` (`Image` + `ImageTexture`, `Nearest`): `332x116` ruined castle header (billowing clouds, hollow moon ring, Bayer horizon dither, offset stone brick courses, crenellations, gabled turret + pennant, pointed arch gatehouse), `64x64` ashlar/dither backdrop tile, and `332x8` stepped masonry divider with central keystone.
  - Upgraded `scripts/woodcut_panel.gd` with integer-snapped filled bookplate rules, corner notches, L-brackets, `3x3` stone rivets, hatching, and recessed composing-trough mode.
  - Added `scripts/carved_block.gd` for heavy dark carved lead-type blocks, keycaps, and menu stone chips (thick pedestal shadows, corner glint, `PLAY`/`P` highlight cue, and `SPACE` diamond ornaments).
  - Overhauled `scenes/main.tscn` and `scripts/main.gd` to a finished title card with zero dev/placeholder labels: castle header + overlapping `TYPECAST` plaque, `PLAY..QUIT` menu spell badges (`PLAY` highlighted, `LOAD` dimmed), `TYPE` composing-stick blocks with blinking 1-bit cursor (`STAMP SPACE TO CAST`), full dark carved 26-key QWERTY + `<-` + `SPACE` tray preview, drifting `CPUParticles2D` dust motes, gentle candle flicker, and `_notification` interrupt stub.

## Next Step (Milestone 1 — PR #2)
- Build **Milestone 1 — PR #2**: unified touch-down / keyboard / mouse carved keycap deck (`press_key_slot(slot_id)` with `event.index` multi-touch), tactile recoil & neighboring-key dip, pre-baked `.wav` audio pool, throttled mobile-guarded haptics, live `PLAY`/`DIAL` menu typing, and `Frostbite` ice shatter.

## Known Issues / Notes
- PR #1.5 awaits runtime visual verification and screenshot check in Godot `4.8.stable` on Oppo A60.
- Verify no horizontal clipping on `TYPECAST`, `PLAY..QUIT` badges, and `QWERTYUIOP` row (`<= 340` px column width) on target portrait devices (~20:9 tall displays included).
