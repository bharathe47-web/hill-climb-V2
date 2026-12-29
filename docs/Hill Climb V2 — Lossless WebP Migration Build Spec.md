# Hill Climb V2 — Lossless WebP Migration (Survival & Endless)

**Branch:** `webp-migration` (created off `reClean`, confirmed clean before creation)\
**Audit source:** `docs/survival_endless_webp_audit_report.md` (779 PNGs audited, read-only — no changes made yet)\
**Status at handoff:** Branch created. `cwebp` is NOT installed yet (`fish: Unknown command: cwebp` confirmed in terminal). Nothing has been converted.

---

## 0. Scope and hard rule

This migration touches **only** the 394 files already cleared in the audit: Category A (Survival-only, eligible ≥4KiB) + Category B (Endless-only, eligible ≥4KiB), 8-bit PNGs only.

**Do not touch, in this pass:**

- Category C (shared assets, 37 PNGs) — separate decision later, higher blast radius.
- Category D (unclear/unreferenced, 265 PNGs) — do not delete or convert anything here until every dynamic/formatted resource-path pattern in scripts has been grepped (see Step 6), not just the one already found in `SurvivalCollectible.gd`.
- `assets/effects/nitro/nitro_boost.png` — 16-bit, lossless WebP is 8-bit/channel only, must stay PNG.
- The 4 flagged 1-bit PNG masks/particles — manual review only, do not auto-convert.
- The 78 tiny <4KiB PNGs — excluded, low ROI, not worth the risk this pass.

Zero-quality-loss bar: a converted file is only kept if it is pixel-for-pixel identical (including fully-transparent pixel RGB values, not just visible pixels) AND smaller than the source PNG. Otherwise revert to PNG for that file.

---

## 1. Install the real tool

Environment is Arch Linux. Install libwebp properly rather than substituting ImageMagick or ffmpeg (both present, but the audit’s benchmark assumptions are built around `cwebp` specifically — switching tools changes the output characteristics):

```bash
sudo pacman -S libwebp
cwebp -version
dwebp -version
```

Confirm both commands resolve before proceeding.

---

## 2. Backup before anything else

```bash
git status   # confirm clean
```

Also copy the full `assets/` tree to a location **outside** the repo (not just relying on git history) as a raw recovery point. State the backup path in the report.

---

## 3. Benchmark sample FIRST — do not jump to full batch

Before converting all 394 files, pick \~15–20 representative files spanning both Category A and B, including a mix of fully-opaque and alpha-transparent images. For each:

```bash
cwebp -lossless -exact -metadata icc -o out.webp in.png
```

`-exact` is required — without it, some encoders alter the RGB values of fully-transparent pixels (invisible but technically a data change), which violates the zero-quality-loss requirement here.

For each sample file, after a Godot reimport, measure and record **three** sizes, not two:

1. Source PNG size
2. Lossless WebP size
3. The resulting `.ctex` size in `.godot/imported/`

**Why this matters:** `project.godot` has `textures/vram_compression/import_etc2_astc=true` with `compress/mode=0`, meaning Godot VRAM-compresses the import regardless of source format. It is possible the `.ctex` output is the same size whether the source was PNG or WebP — in which case this migration shrinks the **repo**, not the **shipped APK/AAB**. Report this finding honestly either way before scaling up; do not assume the repo-size savings carry through.

---

## 4. Verification method (apply to every file, sample and full batch alike)

For each candidate conversion:

- Decode back: `dwebp out.webp -o check.png`
- Confirm pixel-for-pixel identical RGBA between `check.png` and the original source PNG (hash comparison or `compare` from ImageMagick with a zero-difference check)
- Confirm identical dimensions
- Confirm identical alpha channel behavior
- Confirm WebP file size < PNG file size

Only keep the WebP if all checks pass. If any check fails, discard the WebP and keep the original PNG for that file — log it as “reverted” with the reason, don’t silently skip it.

---

## 5. Full bulk conversion (394 eligible files only)

Once the sample benchmark in Step 3 confirms the approach is sound (and you’ve reported whether `.ctex` size actually improves), run the same `cwebp -lossless -exact -metadata icc` conversion + Step 4 verification across all 394 Category A+B eligible files. Log per-file: source size, WebP size, `.ctex` size, verification pass/fail, kept-or-reverted decision.

---

## 6. Update resource references safely

- Update `.tscn`, `.tres`, and `.gd` resource paths from `.png` to `.webp` only for files actually converted and kept.
- Before touching any dynamic/formatted path: grep the entire `scripts/` tree for every string-built resource path pattern (e.g. `%s%s%02d.png`-style formatting), not just the one already found in `SurvivalCollectible.gd`. Update every instance found.
- Only delete the original PNGs for converted-and-kept files, and only after confirming zero remaining references AND after the Step 2 backup is confirmed in place.
- Do not touch anything in Category C or D in this pass.

---

## 7. Reimport and test

Full Godot reimport, then test:

- Survival mode fully
- Endless mode: Normal, Heaven, and Hell, including existing transitions
- Visual check: no missing-texture errors in the console, no transparency/alpha rendering regressions, no visual difference from before conversion

Do not change gameplay, physics, or visuals to make a test pass. Report any pre-existing issue found separately rather than silently fixing it as part of this migration.

---

## 8. Export and measure for real

Only after Steps 1–7 pass: export a test APK and compare its actual size against the known \~400MB baseline. This is the number that matters — repo size reduction alone does not confirm the migration achieved its goal.

---

## 9. Required report

Produce `docs/webp_migration_report.md` containing:

- Tool install confirmation (`cwebp -version` output)
- Backup location
- Sample benchmark results: PNG vs WebP vs `.ctex` size, per sample file, with the finding on whether `.ctex` size actually changes
- Full per-file log for all 394 candidates: source size, WebP size, `.ctex` size, verify pass/fail, kept/reverted
- List of every dynamic resource-path pattern found and updated (beyond the one already known)
- List of files reverted to PNG and why
- Test results for Survival and all three Endless biomes
- Before/after exported APK size, measured, not estimated

Do not claim a step complete without the measured evidence to back it.

---

## 10. Stop conditions

Stop and report rather than proceeding if:

- The sample benchmark shows `.ctex` size doesn’t improve with WebP source (report this, then ask whether to proceed anyway for repo-hygiene reasons only, or halt)
- Any file fails pixel-identity verification and you’re unsure whether to revert or investigate further
- A dynamic resource-path pattern is found that isn’t a simple string-format substitution (i.e. more complex logic than the known `SurvivalCollectible.gd` case)
- Anything in Category C or D seems like it needs to be included — do not expand scope without approval
