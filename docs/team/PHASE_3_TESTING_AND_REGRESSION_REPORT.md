# PHASE 3 – TESTING & REGRESSION REPORT
**Project:** Survival Mode Expansion (Easy, Medium & Hard)  
**Engine:** Godot `4.7.2.stable`  
**Branch / Baseline HEAD:** `feature/gem-system` @ `3a5f5da`  
**Date:** Verification completed after final Phase 3 script & gate edits (`SurvivalCheckpointGate.gd`, `SurvivalRoadZoneGate.gd`, `tests/test_survival_expansion_phase3.gd`)

---

## 1. Phase 3 Test Suite Execution
**Command:** `godot --headless --path . --script tests/test_survival_expansion_phase3.gd`  
**Result:** **EXIT 0 — ALL 7/7 GROUPS PASSED (0 errors, 0 warnings, 0 ObjectDB leaks)**

| Group | Verified Scope | Result |
|---|---|---|
| `[1/7]` Coin Magnet | Lazy ~125m spawn (`coin_magnet.png`), inactive zero-processing, 8s duration / 340px squared-distance pull, `Kind.COIN`-only filter (excludes gems & fuel), single coin collection lock, expiry & `restart_run()` cleanup | **PASS** |
| `[2/7]` Repair Pickup | Mid/late spawn (`<= 2`), `survival_hud_heart_full.png` reuse, `+1` life heal clamped to `max_lives = 3` when damaged, `+15` fuel fallback clamped to `max_fuel` when at full lives, duplicate collect rejection | **PASS** |
| `[3/7]` Treasure Collection | 2 Easy chest spawns, closed->open PNG transition, atomic `+20` coins + `+1` shield gem (`0` fuel), duplicate token claim rejection, `restart_run()` per-run reset, zero premature `SaveManager` mutation | **PASS** |
| `[4/7]` Bonus Coin Zones | 2 zones (`~185m`, `~495m`, `3000 px` length, clear of finish zone), entry-only grants 0, forward complete crossing grants `+15` coins once, reverse exit attempt rejected, duplicate re-crossing rejected | **PASS** |
| `[5/7]` Safe Checkpoints | Exact `270m` and `540m` milestones, airborne overshoot waits until grounded landing, progress tracking `[1]`, `+10` coins reward, duplicate rejection, zero heal/fuel/teleport/reposition, restart reset | **PASS** |
| `[6/7]` Difficulty Isolation | Easy schedules all 10 milestones (`portal_combat_manager == null`); switching `EASY -> MEDIUM -> HARD` tears down Easy nodes (`0` pending / `0` spawned), rejects magnet & Easy reward configs on Medium/Hard, preserves `portal_combat_manager` exclusively on Hard | **PASS** |
| `[7/7]` Balance & Wallet Banking | Full 800m combined bonus total = `90` coins + `2` gems; finish line deactivates magnet and banks total run coins (`wallet_before + 90`) cleanly once to `SaveManager`; subsequent menu exit does not double-bank | **PASS** |

---

## 2. Syntax & Project Import Validation
- **Asset Import (`--headless --path . --import --quit` + `--quit`):** `EXIT 0` — imported `coin_magnet.png`, `treasure_chest_closed.png`, `treasure_chest_open.png`, and compiled all 24 global classes with zero parse/resource errors.
- **Headless GDScript Check (`--check-only -s`):** `EXIT 0` across all 13 scripts in `scripts/modes/survival/expansion/*.gd` plus `scripts/modes/survival/SurvivalController.gd`.

---

## 3. Regression & Baseline Test Suite Execution
All suites below were executed *after* the final Phase 3 code edits.

| Test Script | Exit Code | Outcome Summary |
|---|---|---|
| `tests/test_survival_expansion_phase3.gd` | `0` | **7/7 groups PASSED** (Phase 3 Easy expansion) |
| `tests/test_survival_expansion_phase1.gd` | `0` | **5/5 groups PASSED** (3-difficulty architecture & isolation) |
| `tests/test_survival_expansion_phase2.gd` | `0` | **3/3 groups PASSED** (pickup config & centralized reward handler) |
| `tests/test_survival_three_difficulties_complete.gd` | `0` | **5/5 groups PASSED** (Easy/Medium/Hard core gameplay) |
| `tests/test_survival_destination.gd` | `0` | **PASS — 0 failures** (`800m / 1300m / 2000m` finish gates) |
| `tests/test_survival_mode_complete.gd` | `0` | **8/8 groups PASSED** (scenes, obstacles, lives, HUD, pause/restart) |
| `tests/test_portal_combat_phase9.gd` | `0` | **4/4 groups PASSED** (objective, exit unlock, combat coins, persistence) |
| `tests/test_portal_combat_phase10.gd` | `0` | **4/4 groups PASSED** (multi-wave, dynamic spawns, 19 vehicles, toasts) |
| `tests/test_fuel_consumption_and_collection.gd` | `0` | **PASS — 0 failures** (fuel drain, HUD sync, pause) |
| `tests/test_survival_shield_gems.gd` | `0` | **ALL PASSED** (gem charge, reset, game over cleanup) |
| `tests/test_survival_lives_and_recovery.gd` | `0` | **ALL PASSED** (Easy/Medium/Hard crash recovery & lives) |
| `tests/test_survival_nitro.gd` | `0` | **ALL PASSED** (nitro unlock, purchase & restart reset) |
| `tests/test_survival_collectibles.gd` *(unmodified baseline fixture)* | `1` | **2 known pre-existing failures** (`Fuel can restores 35 (20 -> 55)` and `Fuel never exceeds max (99.9 / 100.0)` — unmodified per Project Architect instruction; coin collection, fuel scheduling, obstacle avoidance, cleanup & restart checks all passed) |

---

## 4. Defect Caught & Fixed During Phase 3 Testing
- During initial `[5/7]` Safe Checkpoint overshoot testing (`+260 px` past gate), `SurvivalCheckpointGate._physics_process()` and `SurvivalRoadZoneGate._physics_process()` initially had `vx <= line_x + LANDED_PAST_LINE` (`<= +220 px` upper cap) instead of `vx > line_x + LANDED_PAST_LINE` matching `SurvivalFinishLine.gd`. Both scripts were fixed to use `>` past `LANDED_PAST_LINE`, after which `[5/7]` and the complete suite passed with `EXIT 0`.
