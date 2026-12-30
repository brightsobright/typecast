# Typecast — Game Design Document (v1.0 Blueprint)

**Status:** Pre-production (core decisions locked; repo under `brightsobright`)
**Platforms / Engine:** Android portrait primary + PC secondary (shared codebase) | Godot `4.8.stable` (`gl_compatibility`)
**Aesthetic:** Cold stark 1-bit pixel woodcut & medieval lead-type spellcasting (zero sci-fi)

---

## 1. Core Pillars
1. **Ultra-Tactile Lead-Type Feel:** Heavy carved keycap physics, neighboring-key dip, pre-baked wood/anvil/harp synth audio, crisp haptic weight classes, wax-seal micro-hitstop, and ink sparks (`CPUParticles2D`).
2. **Absurdly Big Score Cascades:** Balatro-style sequential multiplier popups that physically leap across mutated keycaps.
3. **Competitive & Casual-Friendly:** Rhythm-enhanced Monkeytype flow with zero OS-keyboard autocorrect, separate ruleset/input boards, Daily Seeds, and local/PB Ghost Caret.
4. **Finishable Scope:** Small, typography- and UI-driven Godot project — no heavy 3D, no sprawling sprite pipelines.

---

## 2. Visual Standard (Zero Default Godot UI)
- **Single custom `.tres` Theme from PR #1:** Double-ruled woodcut borders, corner rivets, subtle ink hatching; no default grey Godot controls.
- **2-Font System:** Gothic/woodcut display font for title & Boss banners; crisp monospaced pixel serif/sans for prompts & keycaps.
- **Cold Stark Base Palette (Round 1):**
  - Abyss Black: `#0A0D0C`
  - Slate Shadow: `#191F1D`
  - Iron-Ash Bevel: `#6D7B76`
  - Cold Bone-Frost Ink: `#DCE6E0`
- **Visual Escalation Per Run:**
  - Round 1: Pure cold stark monochrome woodcut.
  - Round 2: Unlocks Crimson Wax (`#B8292F`) for seals, thorns, and high multipliers.
  - Round 3: Unlocks Relic Gold (`#D4A13B`) for gilded keys and cascade crits.
  - Boss Round: Full gilded arcane highlights, heavier frame carvings, denser dust/ash particles, candle-flicker vignette.
- **Resolution Scaling:** Crisp portrait pixel canvas (`360x640`, `Nearest` filter), stretchable middle composing zone for tall phone displays (~20:9), respecting `DisplayServer.get_display_safe_area()` on mobile.

---

## 3. Diegetic Title Screen & Menu
The main menu **is** the live wooden lead-type keyboard. Players type menu spells + `SPACE` to stamp a wax seal and trigger actions (unique opening letters avoid collisions):
- `PLAY` — Start run (`P`)
- `LOAD` — Continue saved run; dimmed if absent (`L`)
- `DIAL` — Settings: SFX volume, music/drone, haptics, screen shake, beat offset ms (`D`)
- `TOME` — Credits, controls, local records / future leaderboards (`T`)
- `QUIT` — Exit (`Q`)
- **Pragmatic Fallbacks:** Direct badge tap works one-handed; sub-screens include a corner back arrow tap button plus typing `BACK`.
- **Easter Eggs (Post-Slice):** `BABEL` scrambles the menu deck; `THOCK` fires an anvil shake.

---

## 4. Controls, Input Router, Rhythm & Spellcasting
- **Unified Input Router:** Route Android touch (`InputEventScreenTouch` press-down, tracking each finger's `event.index` for fast rollover and future chords), PC/Bluetooth keyboard (`InputEventKey`), and PC mouse clicks (`InputEventMouseButton`) into one function (e.g., `press_key_slot(slot_id)`). Disable emulated touch-from-mouse double-firing on desktop.
- **Custom In-Engine Keycap Deck:** Native Godot `Control` grid (no Android OS virtual keyboard). Keep ~8–12 px left/right frame padding on mobile so thumb taps stay clear of Android back-swipe zones.
- **Audio & Haptics:** Pre-generate tiny `.wav` samples once at boot into a small `AudioStreamPlayer` pool (6–8 voices) to prevent budget Android audio stutter. Throttle haptics (~20–25 ms gate) with priority so `SPACE` thuds win. Include a **Beat Offset (ms)** slider in `DIAL` for Bluetooth audio latency.
- **Soft-Sync Rhythm Layer:**
  - Normal letters are **free-tempo**, stepping up an ascending melodic scale (slight ±3–5% organic pitch variation).
  - Rhythm hit window applies strictly to **`SPACE` word seals** and **`SPACE` ice shatters** (on-beat = heavier *THOCK*, wax chord hit, `+Cadence Mult`).
  - Dynamic audio layers scale with streak (quill/wood clacks -> war drum -> lute/organ drone -> steel ring).
- **Spellcasting (Word-Boundary Smart Branching):**
  - Spells charge by sealing ~4–6 clean words.
  - Only eligible **immediately after `SPACE`**. Anti-collision avoids spawning prompts sharing a charged spell's opening letter(s).
  - Typing a ready spell's first letter holds typo detection and renders a gold ghost preview; completing + `SPACE` casts it. Typing a non-matching next key or `BACKSPACE` cleanly cancels back to the prompt.
  - Direct tap on a glowing spell badge acts as an immediate panic override.

---

## 5. Run Structure, Pressure & Modes
- **Standard Run:** **3 × 90s Rounds** (untimed Forge upgrade break between rounds) + **1 × 2:00 Boss** (~6.5 min active typing).
- **Pressure (Dual Track):**
  - **Vitality (100 HP / Wax Seals):** Typos break streak only — they do not deal HP damage directly. HP drops from enemy attack fuses (every ~6–10s; sealing words knocks them back) and hazard hits (e.g., `Forbidden Thorn`).
  - **Enemy HP Quota + Sandglass:** Every word damages the enemy. Reaching 0 Enemy HP early triggers **Overkill Time** for the remaining seconds to farm bonus score & tribute.
- **3 Rulesets (Separate Leaderboards):**
  - `Novice Quill`: No fatal timeout (Overtime drops speed bonus), lighter quotas/curses.
  - `Scribe's Trial`: Strict 90s / 2:00 timers, full 26-key Babel scramble, standard HP pressure.
  - `Iron Quill / Daily Seed`: Seeded globally, tighter quotas, stackable risk/reward Vows.
- **Interrupt Safety:** Auto-pause sandglass and beat clock on `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT`.

---

## 6. Scoring Formula, Curse Caps & Word Pool
$$\text{Word Score} = (\text{Letter Ink} + \text{Flat Ink}) \times (\text{Combo} + \text{Cadence}) \times \text{Key \& Vow Mults}$$
- Sequential cascade playback bounces across triggered keys on `SPACE` seal. Format popups compactly (`1.48M`), full comma-separated `int64` on end totals.
- **Readability Caps:** Max **1 mutation per keycap** at a time; max **2 global deck curses** active simultaneously.
- **Babel Curse:** Full **26-key seeded scramble** (not `ABCDEF`) for chaos and fair Daily Seed competition.
- **Word Pool:** Curated offline `res://data/words.json` (ASCII only, no punctuation, bucketed by length and rare-rune letters). Cap normal prompts at **3–7 chars** (Boss up to **8–9 chars**).

---

## 7. Cross-Platform PC Release Rules
- **Same Codebase:** Build mobile-first on Android `gl_compatibility`; keep architecture desktop-ready without forking scenes.
- **Positional Babel Remap:** On physical/Bluetooth keyboards, `Babel` remaps keys positionally (if `E` scrambles into the `Q` slot on screen, pressing physical `Q` fires `E`).
- **16:9 Desktop Framing:** Center the exact portrait `Typecast` tablet/tome inside a dark moody pixel woodcut desk backdrop (candle glow, inkwell, spare wax stamps, drifting dust motes; side margins reserved for live stats/boards later).
- **Platform Guards:** Wrap `Input.vibrate_handheld()` and `DisplayServer.get_display_safe_area()` behind `OS.has_feature("mobile")`.
- **Fair Input Tags:** Record `"TOUCH"` or `"KB"` in local run telemetry early so future online leaderboards stay split by input type.
- **Deferred Exports:** Park APK, Windows/Linux/macOS exports, and GitHub Actions CI build workflows until v1.0 feels genuinely fun offline.

---

## 8. Scope Lock: v1.0 vs. Post-v1.0 Parking Lot

### In Scope for v1.0 (Finish Line)
- **3 Spells:** `THAW` (chain-shatter all ice), `MEND` (snap Babel/cracks back), `GILD` (3× Ink next 3 words).
- **3 Curses:** `Frostbite` (core hook: frozen key cleared by `SPACE` taps), `Babel` (full 26-key seeded scramble), `Forbidden Thorn` (spiked hazard key, damages HP if tapped).
- **8 Rule-Bending Upgrades (Key Brands & Decrees):** *Siege Mallet* (`SPACE` crack bonus), *Hoarfrost Spill* (shattering spreads ice for Mult), *Domino Stamp* (triggers neighbors), *Blotting Stone* (`BACKSPACE` sacrifices last letter to double next), *Tethered Twin* (vowel pays linked rare rune), *Oath Key* (on-beat press grows permanent Mult), *Babel's Favor* (3× score while scrambled), *Spill the Ink* (first typo cleans nearby curse).
- **Local Save & Telemetry:** `user://save_run.json` (`save_version` integer + 3 isolated deterministic RNG streams: `word`, `curse`, `forge`). Record `seed`, `elapsed_sec`, `keystrokes`, `peak_wpm`, `input_type`, `rules_ver` locally for PB & Top 10.

### Parked Post-v1.0 (Do Not Build During Milestones 1–2)
- Extra spells (`ECHO`, `WARD`, `SEAR`) & Endless mode.
- Wild extra curses (`Wax-Stuck` swipe-up, `Sliding Ledger Row`, `Ink-Blind`, `Iron Chains`, `Warped Proportions`, `Two-Thumb Chords`, `Row Mirror`, `Crumbling Type`).
- Vows (`Vow of Blindness`, `Vow of Hoarfrost`, `Vow of Babel`).
- Online Leaderboards (Talo `TaloDev/godot` v1.4.0+ behind timeouts & offline fallback; test `4.8.stable` compatibility at Milestone 3).
- PB Ghost Caret, Daily Seed rotation, store/PC export presets, GitHub Actions CI.

---

## 9. Milestones (1 Visible Win Per PR)
- **Milestone 1 ("Showstopper Slice"):** Custom cold-stark Theme + 2 pixel fonts -> Diegetic keyboard title screen (`PLAY`, `DIAL`) -> Ultra-tactile unified keyboard (touch-down, recoil, neighbor dip, pre-baked WAV pool, haptics) -> 1 playable 90s screen (composing stick, `SPACE` beat window, wax seal payout, `Frostbite` ice shatter).
- **Milestone 2 ("Full Offline v1.0 Loop"):** 3× 90s + 2:00 Boss loop, HP/attack fuse, Overkill Time, Forge break screen, 3 spells with Smart Branching, 3 curses (incl. seeded `Babel` scramble), 8 upgrades, palette evolution, `LOAD` save/resume, local Top 10 + telemetry.
- **Milestone 3 ("Competition & Release Prep"):** Modes (`Novice`/`Scribe`/`Iron`), Daily Seed, PB Ghost Caret, optional Talo online boards, desktop framing polish, Android/PC exports.

---

## 10. Godot 4.8 Android Technical Rules
- Keep `import/use_multiple_threads=false` in `project.godot`.
- Keep `.godot/` and `.nomedia` ignored in `.gitignore`, and keep `*.import` tracked.
- Renderer: `gl_compatibility` only (`CPUParticles2D`, lightweight shaders/tweens; avoid `GPUParticles2D`, 3D particles, SDFGI, VolumetricFog, SSAO, SSIL).
- Explicit static types everywhere (avoid `:=` on untyped `Dictionary`/`Array`/Variant returns); do not shadow built-ins (e.g., `ord`) or name any custom class `VirtualJoystick`.
- Set `mouse_filter = Control.MOUSE_FILTER_IGNORE` on passive HUD overlays/FX wrappers so touch taps are not swallowed.
- GitHub workflow: branch + PR only (do not ask Antigravity to push directly to `main`, which typically returns HTTP 403). Include Python static checks (case-sensitive `res://` paths, valid `.tscn` `format=3`, verified `@onready` node paths, balanced delimiters, strict types) in every Antigravity coding PR prompt.
