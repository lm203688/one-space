# Release Status - Compile Errors: One Space

Last updated: 2026-12-29

| Area | Status | Evidence / note |
|------|--------|-----------------|
| Local Godot project | DONE | `app/` with Godot 4.8, `export_presets.cfg` (iOS, team 98KA35Y747, bundle `com.lixing.compileerrorsonespace`, 1.0 build 1, min iOS 16.0, project-only export) |
| Content data | DONE | 80 campaign archives across 6 chapters, 8 error types, 366 daily alerts; every repaired document validates as strict JSON |
| Rule tests | DONE | `tests/test_rules.gd`: 3,564 checks, 0 fails |
| UI smoke test | DONE | `tests/smoke_ui.gd`: 296 checks, 0 fails |
| Three-resolution captures | DONE | `shots/` 14 at 360x640; `shots_tall/` 14 at 360x780; `shots_wide/` 14 at 480x640; pointer hit test ok at all three |
| App icon | DONE | `assets/icon.png` 1024x1024 RGB; `web/icon.png` |
| Store frames | DONE | `store/iphone-01..08.png` 1320x2868; `store/ipad-01..06.png` 2064x2752 |
| Web gallery | DONE | `web/shots/shot-01..08.jpg` |
| Contact sheet | DONE | `docs/contact_sheet.png` |
| Pages bundle | DONE | `index.html`, `privacy.html`, `support.html`; `tools/check_pages.py` PASS |
| CI workflow | DONE | run `52464084336` success (import, rules, smoke, icon, three-resolution capture, frames, check_pages) |
| GDD and retrospective | DONE | `docs/GDD.md` including 2026-12-29 retrospective and Book 05 thresholds |
| Metadata draft | DONE | `docs/APP_STORE_METADATA_DRAFT.md` finalized against ASC read-back |
| GitHub repository | DONE | `lm203688/one-space`, initial commit `10e33a49e04ec5a83a61d99f1659f4355c79ca74`; docs follow-up commit updates this file |
| GitHub Pages | DONE | https://lm203688.github.io/one-space/ (200), /privacy.html (200), /support.html (200); Pages build run `52464079199` success |
| ASC app record | DONE | App `6853492484`; bundle `com.lixing.compileerrorsonespace`; SKU `onespace-ios-001`; name `Compile Errors: One Space`; subtitle `Find the Broken Token` |
| Metadata | DONE | description 2,306; keywords 82; promotional text 166; support/marketing/privacy URLs correct; categories GAMES / GAMES_PUZZLE / GAMES_BOARD; copyright `2026 Xing Li`; `whatsNew` empty (PATCH 409 STATE_ERROR, not required) |
| Screenshots | DONE | 8 iPhone + 6 iPad uploaded, all `COMPLETE` |
| Price | DONE | USD 3.99 manual price schedule; read-back customerPrice 3.99 |
| App Privacy | DONE | Data Not Collected, published in ASC web |
| Availability | DONE | 174 of 175 territories available, mainland China (`CHN`) excluded |
| Age rating | DONE | content questionnaire all NONE/False; `FOUR_PLUS` |
| Xcode 27 / iOS 27 archive upload | DONE | `followdeck-ios/.github/workflows/onespace-ios-archive.yml` with concurrency; run `52465388655` success; build 1 `8672ebce-c0f8-4006-8783-e4905a38a95b` VALID, min iOS 16.0, `usesNonExemptEncryption=False`; bound to version 1.0 |
| Review detail and notes | DONE | reviewDetail `9669cb1f-5560-4393-8784-033c8eeac61f`; notes 3,156 chars including recording section |
| Review recording | DONE | review-lab driver `drivers/onespace.gd`, run `52466191659` success; trimmed `onespace-1.0-review-recording.mp4` 720x1280 20 fps H.264 76.40 s 1,518,515 bytes MD5 `9df506e4be5d2d44c977f33b61784466`; ASC attachment `95e3edd9-8db5-4b25-b788-b0e0f2774922` COMPLETE |
| Review submission | DONE | submission `91d22ee4-8378-4c8b-b81a-b076e555f746` `WAITING_FOR_REVIEW` since `2026-12-29T06:48:14.95Z`; item `OTFkMjJlZTQtODM3OC00YzhiLWI4MWEtYjA3NmU1NTVmNzQ2fDZ8ODk5MTk2NTU2`; version 1.0 `8c534310-c734-4179-8d5e-cb4ca94c9b02` `WAITING_FOR_REVIEW` |
| Post-release Windows backup | PENDING | on `READY_FOR_SALE`, back up to `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\OneSpace` (zip + extracted; exclude `.git`, `.godot`, build caches, credentials) and update that folder's `备份清单.md` and `备份校验.json` |

## Next actions

1. Wait for App Store review; on `READY_FOR_SALE`, share https://apps.apple.com/app/id6853492484 and run the Windows local backup.
2. On rejection or metadata rejection, read review detail and messages, fix in a new build or metadata, and resubmit.
3. Start Book 05 (Three Pages) from the GDD section 12 acceptance thresholds.
