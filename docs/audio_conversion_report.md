# Audio Conversion Report — Pre-AAB Optimization

**Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)  
**Branch:** `garage-and-vehicle` (based on `45bb750`)  
**Date:** 2026-12-22  
**Tools used:** `ffmpeg n9.1` (`libvorbis`), `ffprobe n9.1` (`oggenc` not installed)  
**External backup:** `/home/daniel/hill_climb_v2_backups/20261222-175830_pre_aab/`

---

## Summary & Quality Decision

- **Total game audio inventoried** (excluding `.git/`, `.godot/`, and `.gdignore`d `aaaaa/`): **49 files — `50,672,363` bytes (`48.32 MiB`)**
  - **11 MP3 files:** `35,380,915` bytes (`33.74 MiB`) — 9 background music tracks, 1 wind ambience loop, 1 short stinger SFX
  - **13 OGG Vorbis files:** `8,545,942` bytes (`8.15 MiB`) — already Vorbis; **not re-encoded**
  - **25 WAV files:** `6,745,506` bytes (`6.43 MiB`) — gameplay/UI/pickup/engine SFX and short ambience
- **WAV music masters found:** **0** (all background music tracks exist only as already-lossy MP3 files).
- **Files converted in this pass:** **0**
- **Reason:** Per the audio quality rule (*"If an existing track is MP3-only and no lossless master exists, do not blindly transcode it. Compare the original MP3 with a high-quality OGG candidate and document the trade-off"*), encoding 256 kbps MP3 sources to high-quality Vorbis (`q=8–9`) introduces a lossy→lossy generation loss while making almost every track **larger** (`q=9`) or giving negligible/negative savings (`q=8`). For the 108.7–128 kbps MP3s, even `q=6` **increases** file size by **+24% to +30%**.

---

## Benchmark: MP3 Sources vs OGG Vorbis (`libvorbis`) Candidates

| Original File | Source Codec / Spec | Duration | Original Size | OGG q6 (~192k) | OGG q8 (~256k) | OGG q9 (~320k) | Decision |
|---|---|---:|---:|---:|---:|---:|---|
| `assets/environments/heaven/audio/heaven.mp3` | MP3 44.1 kHz 2ch 256 kbps | 276.04 s | `8.42 MiB` | `5.86 MiB` (`+30.4%`) | `7.36 MiB` (`+12.6%`) | `9.21 MiB` (`-9.3%`) | **Skipped** (MP3-only; lossy→lossy) |
| `assets/audio/music/interface_menu_music.mp3` | MP3 44.1 kHz 2ch 256 kbps | 157.05 s | `4.79 MiB` | `3.39 MiB` (`+29.2%`) | `4.69 MiB` (`+2.1%`) | `5.76 MiB` (`-20.2%`) | **Skipped** (MP3-only; lossy→lossy) |
| `assets/audio/indian_roads/music/hitslab-indian-indian-music-634358.mp3` | MP3 44.1 kHz 2ch 256 kbps | 138.03 s | `4.21 MiB` | `3.20 MiB` (`+24.1%`) | `4.38 MiB` (`-3.9%`) | `5.37 MiB` (`-27.5%`) | **Skipped** (MP3-only; q8 larger) |
| `assets/environments/hell/audio/hell.mp3` | MP3 44.1 kHz 2ch 256 kbps | 133.02 s | `4.06 MiB` | `3.05 MiB` (`+24.9%`) | `4.05 MiB` (`+0.3%`) | `5.19 MiB` (`-28.0%`) | **Skipped** (MP3-only; q8 ~0%) |
| `assets/audio/music/normal.mp3` | MP3 44.1 kHz 2ch 256 kbps | 105.85 s | `3.23 MiB` | `2.36 MiB` (`+27.0%`) | `3.37 MiB` (`-4.5%`) | `4.15 MiB` (`-28.6%`) | **Skipped** (MP3-only; q8 larger) |
| `assets/audio/survival/music/easy-survial.mp3` | MP3 44.1 kHz 2ch 256 kbps | 102.58 s | `3.13 MiB` | `2.35 MiB` (`+25.1%`) | `3.26 MiB` (`-4.1%`) | `4.08 MiB` (`-30.3%`) | **Skipped** (MP3-only; q8 larger) |
| `assets/audio/survival/music/hard.mp3` | MP3 48.0 kHz 2ch 256 kbps | 88.39 s | `2.70 MiB` | `1.76 MiB` (`+34.6%`) | `2.46 MiB` (`+8.7%`) | `3.08 MiB` (`-14.1%`) | **Skipped** (MP3-only; lossy→lossy) |
| `assets/audio/survival/music/survival-mid.mp3` | MP3 44.1 kHz 2ch 256 kbps | 74.14 s | `2.26 MiB` | `1.58 MiB` (`+30.3%`) | `2.02 MiB` (`+10.9%`) | `2.60 MiB` (`-15.0%`) | **Skipped** (MP3-only; lossy→lossy) |
| `assets/audio/music/background_music_happy_adventure.mp3` | MP3 44.1 kHz 2ch 108.7 kbps | 46.79 s | `0.61 MiB` | `0.79 MiB` (`-29.7%`) | `1.08 MiB` (`-77.6%`) | `1.30 MiB` (`-113.5%`) | **Skipped** (all OGG larger) |
| `assets/environments/heaven/audio/ambience_wind_soft.mp3` | MP3 44.1 kHz 2ch 128 kbps | 18.69 s | `0.29 MiB` | `0.36 MiB` (`-24.2%`) | `0.47 MiB` (`-62.9%`) | `0.60 MiB` (`-109.1%`) | **Skipped** (all OGG larger) |
| `assets/environments/heaven/audio/wind_chimes_settle.mp3` | MP3 44.1 kHz 2ch 128 kbps | 2.50 s | `0.04 MiB` | — | — | — | **Skipped** (short SFX stinger) |

*(Note: Percentage saved is `(orig - candidate) / orig × 100`. Negative means the OGG file is larger.)*

---

## Notable Existing OGG & WAV Files (Left Untouched)

- `assets/environments/hell/audio/hell_dark_ambient.ogg` — `3,163,657` bytes (`3.02 MiB`), Vorbis 44.1 kHz 2ch **~500 kbps**, 67.99 s. Already OGG; **not re-encoded**. (Candidate for re-encoding from a lossless master if supplied later, as 500 kbps is unusually high for ambience.)
- `assets/garage/06_audio/ambience/sfx_garage_ambience.ogg` — `2,485,366` bytes (`2.37 MiB`), Vorbis 44.1 kHz 2ch 160 kbps, 123.00 s. Already OGG; untouched.
- `assets/audio/survival/music/survival_main_theme_loop.ogg` — `2,293,933` bytes (`2.19 MiB`), Vorbis 44.1 kHz 2ch 192 kbps, 96.00 s (`loop=true`). Already OGG; untouched.
- `assets/audio/sfx/ui/game_over_sound.wav` — `3,025,034` bytes (`2.88 MiB`), `pcm_f32le` 44.1 kHz 2ch, 8.57 s. UI stinger SFX (unusually stored as 32-bit float WAV); left untouched for lossless preservation — converting from 32-bit float WAV to OGG `q=8` or 16-bit PCM WAV would save `~1.5–2.7 MiB` if approved later.
- All other 24 WAV files (`3.55 MiB` total) are short SFX (`0.16–4.24 s`) and were kept in WAV for low-latency mobile playback.

## Optional Follow-Up (Requires Explicit Approval)
If lossless WAV masters are unavailable and you explicitly accept a lossy→lossy transcode, converting the **8× 256 kbps MP3 music tracks** to OGG Vorbis **`q=6` (~192 kbps)** would save **`~9.26 MiB`** actual disk space (`32.80 MiB` → `23.54 MiB`), while keeping `background_music_happy_adventure.mp3` and `ambience_wind_soft.mp3` as MP3. No audio references or bus assignments (`default_bus_layout.tres`: `Music -4 dB`, `Ambience -14 dB`, `SFX -6 dB`, `UI -6 dB`) were modified in this pass.
