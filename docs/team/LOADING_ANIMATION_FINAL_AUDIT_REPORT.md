# Loading Animation: Final Audit Report

Date: 2026-12-23. Status: **waiting for the project owner's approval.**

## Verification

| Requirement | Status |
| --- | --- |
| Old loading animation removed | Done |
| New animation matches the supplied video | Done, compared frame by frame |
| Works for startup, Endless, Survival and Indian Roads | Done |
| Real loading progress, no early 100 % | Done |
| No duplicate screens, cleaned up after use | Done |
| Existing regression tests | **Not run** |
| Android device test | **Not run** |

## Scope

- The only existing script changed is `scripts/core/Main.gd` (scene loading and switching).
- No menu, garage, vehicle, gameplay, economy, terrain, obstacle or sound file was edited.
- One behaviour change outside the visuals: modes now load on entry instead of all at startup. Real
  progress needs this.
- The deletions under `aaaaa/` were already in the working tree and were left alone.
- Nothing has been committed.

## Remaining

1. Run the existing regression tests and update those that expect a mode to open instantly.
2. Test on an Android phone with Godot 4.7.2, especially the pause at 99 % when entering Survival.
3. Decide whether the 4 second minimum is right.
