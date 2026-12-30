# AGENTS.md — Typecast

Always read `docs/GDD.md` and `STATE.md` before making changes.

## Project Identity
- **Game:** Typecast — medieval fantasy letterpress / movable lead-type typing roguelike (ZERO sci-fi / terminal flavoring).
- **Platforms:** Android portrait primary + PC secondary (shared codebase).
- **Engine:** Godot `4.8.stable` using `gl_compatibility` renderer (`360x640`, `Portrait`, `stretch/mode=viewport`, `stretch/aspect=expand`, `Nearest` texture filter, `import/use_multiple_threads=false`).
- **GitHub:** `brightsobright` (branch + PR workflow only; do not push directly to `main`, which typically returns HTTP 403).

## Visual & Design Laws (Non-Negotiable)
- **Zero default Godot UI:** Every visible screen uses the shared custom woodcut `.tres` Theme (double-ruled borders, rivets, no default grey controls).
- **Cold stark Round 1 palette:**
  - Abyss Black: `#0A0D0C`
  - Slate Shadow: `#191F1D`
  - Iron-Ash Bevel: `#6D7B76`
  - Cold Bone-Frost Ink: `#DCE6E0`
- **Escalation colors (Rounds 2+):** Crimson Wax `#B8292F`, Relic Gold `#D4A13B`.
- **2-font system:** Gothic/woodcut display font for title/Boss banners + crisp monospaced pixel serif/sans for prompts & keycaps.
- **Diegetic menu:** Main menu is the live wooden keyboard; menu spells (`PLAY`, `LOAD`, `DIAL`, `TOME`, `QUIT`) use unique first letters + `SPACE` wax seal, with tap fallback.
- **Scope lock:** Stay strictly inside Milestone 1 / v1.0 scope in `docs/GDD.md`. Do not pull in parked features (extra spells/curses, Vows, Endless, Talo online boards, exports, GitHub Actions CI) unless explicitly asked.

## Godot 4.8 Android & PC Safety Rules
- **Input:** Route `InputEventScreenTouch` (press-down with `event.index` multi-touch, never release-only `Button`), `InputEventKey`, and `InputEventMouseButton` into one unified handler (`press_key_slot(slot_id)`). Leave ~8–12 px horizontal padding on mobile against Android back-swipe zones.
- **Platform guards:** Guard `Input.vibrate_handheld()` and `DisplayServer.get_display_safe_area()` behind `OS.has_feature("mobile")`.
- **Renderer safety:** `gl_compatibility` only (`CPUParticles2D`, lightweight shaders/tweens). Avoid `GPUParticles2D`, 3D particles, SDFGI, VolumetricFog, SSAO, or SSIL.
- **Touch safety:** Set `mouse_filter = Control.MOUSE_FILTER_IGNORE` on passive HUD overlays, particles, and FX wrappers so taps are never swallowed.
- **Static typing:** Explicit static types everywhere in GDScript (avoid `:=` on untyped `Dictionary`/`Array`/Variant returns). Do not shadow built-ins (e.g., `ord`).
- **Class names:** Never name a custom class `VirtualJoystick` (collides with Godot 4.8 built-in node); check new `class_name` declarations against native Godot 4.8 classes.
- **Imports & cache:** Never edit or track `.godot/` or `.nomedia`; keep `*.import` tracked and `import/use_multiple_threads=false`.
- **No headless Godot in container:** Because Antigravity has no Godot headless runner, run Python static verification before opening every PR:
  1. Case-sensitive `res://` path check across `.gd`, `.tscn`, and `.tres`.
  2. Valid `.tscn` header (`format=3`) and matching ext_resource/sub_resource references.
  3. `@onready` node paths exist in their corresponding `.tscn`.
  4. Balanced GDScript delimiters and basic static-type sanity checks (flag risky `:=` on `.get()` / dict lookups).
- Keep PRs small (1 PR = 1 visible win) and update `STATE.md` at the end of every PR.
