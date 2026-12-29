# Release Status - Compile Errors: One Space

Last updated: 2026-12-29

| Area | Status | Evidence / note |
|------|--------|-----------------|
| Local Godot project | DONE | `app/` with `project.godot`, `scenes/Main.tscn`, `export_presets.cfg` (iOS, team 98KA35Y747, bundle `com.lixing.compileerrorsonespace`, 1.0 build 1, min iOS 16.0, project-only export) |
| Content data | DONE | 80 campaign archives across 6 chapters, 8 error types, 366 daily alerts; every repaired document validates as strict JSON |
| Rule engine | DONE | `scripts/engine.gd` |
| UI and art | DONE | `scripts/main.gd`: title, six shifts, editor, daily alert, codex, settings; procedural heartbeat, grid and icon; synthesized tones |
| Rule tests | DONE | `tests/test_rules.gd`: 3,564 checks, 0 fails |
| UI smoke test | DONE | `tests/smoke_ui.gd`: 296 checks, 0 fails |
| Three-resolution captures | DONE | `shots/` 14 at 360x640; `shots_tall/` 14 at 360x780; `shots_wide/` 14 at 480x640; pointer hit test ok at all three |
| App icon | DONE | `assets/icon.png` 1024x1024 RGB; `web/icon.png` |
| Store frames | DONE | `store/iphone-01..08.png` 1320x2868; `store/ipad-01..06.png` 2064x2752 |
| Web gallery | DONE | `web/shots/shot-01..08.jpg` |
| Contact sheet | DONE | `docs/contact_sheet.png` |
| Pages bundle | DONE | `index.html`, `privacy.html`, `support.html`; `tools/check_pages.py` PASS |
| CI workflow | TODO | `.github/workflows/ci.yml` written; first run pending push |
| GDD | DONE | `docs/GDD.md` |
| Metadata draft | DONE | `docs/APP_STORE_METADATA_DRAFT.md` |
| GitHub repository | TODO | target `lm203688/one-space` |
| GitHub Pages | TODO | target https://lm203688.github.io/one-space/ |
| ASC app record | TODO | bundle `com.lixing.compileerrorsonespace` |
| Metadata, screenshots, price, privacy, availability | TODO | $3.99; 8 iPhone + 6 iPad frames; Data Not Collected; 174 territories with mainland China excluded |
| Xcode 27 / iOS 27 archive upload | TODO | followdeck-ios workflow `onespace-ios-archive.yml` |
| Review recording and 2.1 notes | TODO | review-lab driver `onespace.gd`; attach to appStoreReviewDetail |
| Review submission | TODO | version 1.0 |
| Post-release Windows backup | PENDING | `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\OneSpace` after release |

## Next actions

1. Push repository, enable Pages, watch CI.
2. Create ASC app record and bundle ID; write metadata, price, availability, privacy, screenshots.
3. Archive/upload build 1 through Xcode 27 workflow, bind, record review video, attach, submit.
4. On `READY_FOR_SALE`, run the Windows local backup.