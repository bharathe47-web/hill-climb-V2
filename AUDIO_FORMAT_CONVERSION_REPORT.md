# Audio Format Conversion Report

Date: 2026-12-26. Tools: FFmpeg/FFprobe (libmp3lame, libvorbis) and Godot 4.8, all already installed.

**Result:** 13 files converted, 0 failed. All original audio files are preserved. Nothing was staged or committed.

Converted files are in a `converted/` subfolder next to each original, with the same base name. This avoids overwriting MP3 originals, and existing tests that check names such as `heaven.mp3` still match.

## Summary by category

| Category | Required | Outcome |
|---|---|---|
| Long background music | MP3 96–128k | 8 converted to 128k. `background_music_happy_adventure.mp3` already complied (about 109k), so it was not re-encoded |
| Menu background music | MP3 96–128k | 1 converted to 128k |
| Loading music | MP3 96–128k | No loading music found in the project |
| Car engine | OGG, loop on | 1 converted, loop on |
| Nitro | OGG, loop if continuous | 1 converted, loop off: it plays once per activation |
| Environmental | OGG, loop on | 2 converted, loop on. 10 were already OGG Vorbis; the garage ambience loop flag was turned on |
| Car collision | WAV | Already WAV |
| Coin collection | WAV | Already WAV |
| Button clicks | WAV | Already WAV |
| Jump and landing | WAV | Landing already WAV. No jump sound found |

## Converted files

Sizes in bytes, durations in seconds (FFprobe). Loop is the Godot import setting.

| Category | Original | Original format | Converted | New format | Size | Duration | Rate / channels | Loop |
|---|---|---|---|---|---|---|---|---|
| Environment | `assets/audio/ambience/countryside_wind_ambience.wav` | wav/pcm_s16le | `assets/audio/ambience/converted/countryside_wind_ambience.ogg` | ogg/vorbis | 747,196 → 73,995 | 4.235 → 4.235 | 44100 Hz / 2 ch | off → on |
| Background music | `assets/audio/indian_roads/music/hitslab-indian-indian-music-634358.mp3` | mp3/mp3 256k | `assets/audio/indian_roads/music/converted/hitslab-indian-indian-music-634358.mp3` | mp3/mp3 128k CBR | 4,416,992 → 2,209,376 | 138.031 → 138.031 | 44100 Hz / 2 ch | off → off |
| Menu music | `assets/audio/music/interface_menu_music.mp3` | mp3/mp3 256k | `assets/audio/music/converted/interface_menu_music.mp3` | mp3/mp3 128k CBR | 5,025,541 → 2,513,650 | 157.048 → 157.048 | 44100 Hz / 2 ch | off → off |
| Background music | `assets/audio/music/normal.mp3` | mp3/mp3 256k | `assets/audio/music/converted/normal.mp3` | mp3/mp3 128k CBR | 3,387,141 → 1,694,450 | 105.848 → 105.848 | 44100 Hz / 2 ch | off → off |
| Nitro | `assets/audio/sfx/engine/engine_acceleration_rev_high.wav` | wav/pcm_s16le | `assets/audio/sfx/engine/converted/engine_acceleration_rev_high.ogg` | ogg/vorbis | 55,760 → 12,286 | 0.631 → 0.631 | 44100 Hz / 1 ch | off → off |
| Engine | `assets/audio/sfx/engine/engine_idle_loop.wav` | wav/pcm_s16le | `assets/audio/sfx/engine/converted/engine_idle_loop.ogg` | ogg/vorbis | 76,332 → 15,537 | 0.864 → 0.864 | 44100 Hz / 1 ch | off → on |
| Background music | `assets/audio/survival/music/easy-survial.mp3` | mp3/mp3 256k | `assets/audio/survival/music/converted/easy-survial.mp3` | mp3/mp3 128k CBR | 3,282,651 → 1,642,205 | 102.583 → 102.583 | 44100 Hz / 2 ch | off → off |
| Background music | `assets/audio/survival/music/hard.mp3` | mp3/mp3 256k | `assets/audio/survival/music/converted/hard.mp3` | mp3/mp3 128k CBR | 2,828,544 → 1,415,085 | 88.392 → 88.392 | 48000 Hz / 2 ch | off → off |
| Background music | `assets/audio/survival/music/survival-mid.mp3` | mp3/mp3 256k | `assets/audio/survival/music/converted/survival-mid.mp3` | mp3/mp3 128k CBR | 2,372,336 → 1,187,048 | 74.135 → 74.136 | 44100 Hz / 2 ch | off → off |
| Background music | `assets/audio/survival/music/survival_main_theme_loop.ogg` | ogg/vorbis 192k | `assets/audio/survival/music/converted/survival_main_theme_loop.mp3` | mp3/mp3 128k CBR | 2,293,933 → 1,537,297 | 96.004 → 96.004 | 44100 Hz / 2 ch | on → on |
| Environment | `assets/environments/heaven/audio/ambience_wind_soft.mp3` | mp3/mp3 128k | `assets/environments/heaven/audio/converted/ambience_wind_soft.ogg` | ogg/vorbis | 300,137 → 372,740 | 18.687 → 18.687 | 44100 Hz / 2 ch | off → on |
| Background music | `assets/environments/heaven/audio/heaven.mp3` | mp3/mp3 256k | `assets/environments/heaven/audio/converted/heaven.mp3` | mp3/mp3 128k CBR | 8,833,149 → 4,417,454 | 276.036 → 276.036 | 44100 Hz / 2 ch | off → off |
| Background music | `assets/environments/hell/audio/hell.mp3` | mp3/mp3 256k | `assets/environments/hell/audio/converted/hell.mp3` | mp3/mp3 128k CBR | 4,256,496 → 2,129,128 | 133.016 → 133.016 | 44100 Hz / 2 ch | off → off |

Total: 37,876,208 → 19,220,251 bytes. Largest duration difference: 0.02 ms.

## Already in the required format (not re-encoded)

| Category | File | Encoding | Size | Duration | Rate / channels |
|---|---|---|---|---|---|
| Collision | `assets/audio/survival/sfx/asteroids/flaming_asteroid_impact.wav` | pcm_s16le | 68,840 | 0.780 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/asteroids/normal_asteroid_impact.wav` | pcm_s16le | 37,088 | 0.420 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/asteroids/stone_rock_crash_heavy.wav` | pcm_s16le | 48,554 | 0.550 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/food/food_coconut_bounce.wav` | pcm_s16le | 30,912 | 0.350 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/food/food_impact_crisp_thud.wav` | pcm_s16le | 24,740 | 0.280 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/food/food_impact_soft_squish.wav` | pcm_s16le | 39,734 | 0.450 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/food/food_pani_puri_pop.wav` | pcm_s16le | 19,448 | 0.220 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/other/pothole_suspension_thud.wav` | pcm_s16le | 30,912 | 0.350 | 44100 Hz / 1 ch |
| Collision | `assets/audio/survival/sfx/shield/shield_impact.wav` | pcm_s16le | 83,022 | 0.940 | 44100 Hz / 1 ch |
| Coin collection | `assets/audio/sfx/pickups/coin_collection_sound.wav` | pcm_s16le | 450,638 | 2.554 | 44100 Hz / 2 ch |
| Button click | `assets/audio/sfx/ui/ui_button_click.wav` | pcm_s24le | 60,390 | 0.228 | 44100 Hz / 2 ch |
| Button click | `assets/garage/06_audio/ui/sfx_button_click.wav` | pcm_s24le | 60,390 | 0.228 | 44100 Hz / 2 ch |
| Button click | `assets/garage/06_audio/ui/sfx_nav_feedback.wav` | pcm_s16le | 63,318 | 0.359 | 44100 Hz / 2 ch |
| Landing | `assets/audio/sfx/vehicle/vehicle_landing_thud.wav` | pcm_s16le | 51,244 | 0.580 | 44100 Hz / 1 ch |

Food, pothole, asteroid and shield impacts are counted as collision sounds because they play on impact.

| Environmental OGG file | Size | Duration | Rate / channels | Loop |
|---|---|---|---|---|
| `assets/effects/wind/audio/ambience/wind_ambience_loop.ogg` | 213,146 | 16.000 | 44100 Hz / 2 ch | on |
| `assets/effects/wind/audio/gusts/wind_gust_01_soft.ogg` | 34,211 | 2.200 | 44100 Hz / 2 ch | off |
| `assets/effects/wind/audio/gusts/wind_gust_02_breeze.ogg` | 39,310 | 2.600 | 44100 Hz / 2 ch | off |
| `assets/environments/heaven/audio/ascent_wind_whoosh.ogg` | 41,362 | 4.000 | 44100 Hz / 1 ch | on |
| `assets/environments/hell/audio/collapse_rumble.ogg` | 16,151 | 2.345 | 44100 Hz / 1 ch | off |
| `assets/environments/hell/audio/hell_dark_ambient.ogg` | 3,163,657 | 67.988 | 44100 Hz / 2 ch | on |
| `assets/environments/hell/audio/hell_fire_crackle.ogg` | 22,784 | 3.545 | 44100 Hz / 1 ch | on |
| `assets/environments/hell/audio/landslide_scrape_loop.ogg` | 18,488 | 1.800 | 44100 Hz / 1 ch | on |
| `assets/environments/hell/audio/lava_melt_sizzle.ogg` | 22,935 | 1.900 | 44100 Hz / 1 ch | off |
| `assets/garage/06_audio/ambience/sfx_garage_ambience.ogg` | 2,485,366 | 123.000 | 44100 Hz / 2 ch | on (was off; **changed**) |

The wind gusts, `collapse_rumble` and `lava_melt_sizzle` are one-shot effects, so their loop setting was left off.

## Updated references

- `assets/audio/ambience/converted/countryside_wind_ambience.ogg`: `scenes/game/Game.tscn`, `scripts/environment/BiomeEnvironmentHost.gd`
- `assets/audio/indian_roads/music/converted/hitslab-indian-indian-music-634358.mp3`: `scripts/modes/indian_roads/IndianRoadsControllerV2.gd`
- `assets/audio/music/converted/interface_menu_music.mp3`: `scenes/main/MainMenu.tscn`
- `assets/audio/music/converted/normal.mp3`: `scripts/environment/BiomeEnvironmentHost.gd`
- `assets/audio/sfx/engine/converted/engine_acceleration_rev_high.ogg`: EngineAudio/NitroAudio streams in all 20 `scenes/vehicle/*.tscn` files
- `assets/audio/sfx/engine/converted/engine_idle_loop.ogg`: EngineAudio/NitroAudio streams in all 20 `scenes/vehicle/*.tscn` files
- `assets/audio/survival/music/converted/easy-survial.mp3`: `scripts/modes/survival/SurvivalController.gd`
- `assets/audio/survival/music/converted/hard.mp3`: `scripts/modes/survival/SurvivalController.gd`
- `assets/audio/survival/music/converted/survival-mid.mp3`: `scripts/modes/survival/SurvivalController.gd`
- `assets/audio/survival/music/converted/survival_main_theme_loop.mp3`: `scenes/modes/survival/Survival.tscn`, `scripts/modes/survival/SurvivalController.gd`
- `assets/environments/heaven/audio/converted/ambience_wind_soft.ogg`: `scripts/environment/BiomeEnvironmentHost.gd`
- `assets/environments/heaven/audio/converted/heaven.mp3`: `scripts/environment/BiomeEnvironmentHost.gd`
- `assets/environments/hell/audio/converted/hell.mp3`: `scripts/environment/BiomeEnvironmentHost.gd`
- `assets/garage/06_audio/ambience/sfx_garage_ambience.ogg.import`: `loop=false` → `loop=true` (import setting only)

Volume, pitch, buses, triggers and scripts' logic were not edited.

## Loop behaviour

- **Engine:** previously restarted by script each time the clip ended; now loops natively. The loop period in Godot is exactly the source length (38,106 samples), with no click or gap at the seam.
- **Normal and heaven ambience: audible change.** The biome host had no restart code, so these stopped after one play (4.2 s and 18.7 s). With the required "loop on" they now play continuously.
- **Garage ambience: audible change after 123 s.** It used to stop there and now repeats.
- **Music:** loop flags are unchanged. Menu, Survival and Indian Roads music is still restarted by script. Normal, heaven and hell biome music still plays once and stops, as before.
- **`survival_main_theme_loop`:** Godot reports about 49 ms of trailing MP3 padding, so its loop would have a tiny gap. The game replaces this track with the difficulty music at startup.

## Skipped: category not certain or not in the table

- `tire_rolling_skid_loop.wav`: tyre skid, not a listed category
- `fuel_collection_sound.wav`: used for both fuel and nitro **pickups**; a collection chime, not the nitro boost
- `sfx_vehicle_selection.wav`: garage selection sound, not a running engine
- `wind_chimes_settle.mp3`: one-shot musical stinger (already MP3 128k)
- `gem_pickup.wav`, `gem_sparkle.ogg`, `game_over_sound.wav`, `obstacle_warning_blip.wav`, `shield_activate.wav`, `shield_deactivate.wav`, `shield_expire.wav`: not listed

## Validation

- Codec, container, MP3 bitrate, sample rate, channels and duration checked with FFprobe on every converted file: all pass.
- Godot loads all 102 scenes and all 49 referenced audio files; none missing.
- Average levels match the originals to within about 0.1 dB. The MP3 encoder lowers volume by 5% at 128k, so an exact counter-gain was applied.
- Every changed line in tracked files is an audio path/UID or a loop flag.
- FFmpeg decodes the two mono engine OGGs 128 samples (3 ms) short. In Godot the engine loop plays at full length.
- MP3 and Vorbis are lossy. Most music sources were already lossy, so a small quality loss from re-encoding is unavoidable.

### Existing tests

Ten related test scripts were run before and after, on a scratch copy with separate save data. Eight finish successfully both times. Two fail **both before and after** the change:

- `test_heaven_ramp_transition`: vehicle launch/physics checks fail, and the count varies per run (21 log lines before; 3 and 20 after)
- `test_main_menu_and_save`: stops at the assertion "SceneContainer should initially hold MainMenu"

`test_settings_and_audio_boost` and `test_vintage_car_garage` finish successfully but log the same scene/script load errors before and after.

No listening test was done; checks were by measurement only.

## Note on app size

The export preset includes all resources, so the preserved originals (37.9 MB) still ship alongside the converted files (19.2 MB). The app gets smaller only once the originals are removed or excluded from export.

## Scope

No images, UI, gameplay logic, physics, project settings or build configuration were intentionally modified. Godot's git-ignored `.godot/` import cache was refreshed.
