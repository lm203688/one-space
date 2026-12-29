# Compile Errors: One Space - Game Design Document

Status: M2 complete, release candidate for App Store version 1.0 (build 1).
Date: 2026-12-29.
Series: Compile Errors / Volume II, Book 04 (adapted from Volume 20, "The Deleted Line of JSON").

## 1. High concept

A midnight syntax-repair puzzle. One fictional configuration file has one corrupted token. Put the cursor on that token, choose the exact replacement from three candidates, and the parser accepts the file. Eighty campaign archives across six shifts, one seeded Daily Alert for every calendar date, eight catalogued syntax faults, and a one-line-fix rating for a clean first repair.

Hook: "One missing quote stopped the platform at 02:17. You have one cursor and one repair."

## 2. Player fantasy and pillar

- Fantasy: the calm on-call engineer who reads one bad line correctly while everyone else is panicking.
- Core verb: locate the broken token, then select the exact repair.
- Pillar: one file, one corrupted token, one exact repair. There is never a second change to make.
- Tone: quiet terminal concentration, not horror and not hacker fantasy. No real companies, services, people, networks or incidents appear.

## 3. Core loop

1. Read the file: keys are cyan, strings amber, literals pink, structural brackets pale. One token breaks syntax.
2. Tap the token in the editor. An amber box marks the cursor and the PATCH CURSOR dock opens with three replacement candidates.
3. Choose the replacement.
   - Correct token and correct repair: the token is substituted, the status pill turns RESTORED, and the bottom dock shows PATCH ACCEPTED / FILE PARSES CLEAN.
   - Wrong token or wrong repair: one miss is recorded, the editor shakes, the selected token flashes red, the cursor clears, and the file text is untouched.
4. RUN VALIDATOR (optional, once per archive) reports the first fault as `line NN, col NN: ...` and tints that line. It never names the token or the repair.
5. Rating: first repair with zero misses and unused validator = ONE-LINE FIX. Any other solved path = RESTORED. Replaying a RESTORED archive cleanly upgrades it to ONE-LINE FIX.

There is no timer, no fail screen, no life limit and no dead end.

## 4. Content structure

- 80 campaign archives, deterministic and hand-tuned in code (`tools/gen_levels.py`):
  - Shift 01 Night Shift: 12 archives, 11 lines each, one nested object.
  - Shift 02 Change Window: 14 archives, 16 lines each, two nested objects.
  - Shift 03 Monitoring: 14 archives, 16 lines each, object plus alerts block.
  - Shift 04 Review: 14 archives, 15 lines each, object plus array.
  - Shift 05 Gray Release: 14 archives, 15 lines each, alerts plus array.
  - Shift 06 Recovery: 12 archives, 15-16 lines each, mixed nested blocks.
- 366 Daily Alerts: one deterministic archive per calendar date, including February 29. Same file, fault and repair for every player; stored per local date with the earned rating.
- Error Codex: eight fault types. Each entry is logged the first time an archive carrying it is closed. Entries remain visible as UNSEEN before discovery.
  1. Missing quote: a string opens but never closes.
  2. Extra comma: a value is followed by two commas.
  3. Missing comma: two fields touch with no separator.
  4. Wrong bracket: a block opens as one shape and closes as another.
  5. Misspelled key: a familiar setting is spelled almost right.
  6. Bad literal: true, false or null is misspelled.
  7. Missing colon: a key has no colon before its value.
  8. Stray semicolon: a semicolon replaces the comma after a value.
- Campaign type distribution: missing_quote 10, extra_comma 13, missing_comma 5, wrong_bracket 7, misspelled_key 15, bad_literal 13, missing_colon 10, stray_semicolon 7 (total 80). Every type appears in the campaign.
- Every archive has exactly three distinct options with one correct answer, and its corrupted token differs from the correct token. Every repaired document is parsed as strict JSON during generation and again in the rules test.

## 5. Interface and visual direction

- Palette: midnight indigo background (#070b18), indigo panels (#0f1930), terminal cyan (#67e8f9), restore teal (#5eead4), alarm red (#ff4d5f), amber values (#ffc857), violet numbers (#c4b5fd), pink literals (#f472b6).
- Typography: Lato Black for display titles; Lato Bold/Regular for prose; ShareTechMono for editor code, labels and buttons. All fonts are bundled with OFL licences.
- Screens:
  - Title: animated heartbeat trace, oversized ONE / SPACE, 02:17 pager alert, a live-looking broken `master.json` card with the missing quote underlined, START SHIFT, DAILY ALERT, ERROR CODEX, SETTINGS.
  - The Six Shifts: six chapter cards with per-shift colour rail, restored count and mini progress bar.
  - Editor / archive: header with archive number, file name and UNPATCHED/RESTORED pill; syntax-coloured monospaced code panel with line numbers and per-token hit rects; bottom dock with validator diagnostic, validator button, miss counter, selected line/token readout and three patch options. Solved state replaces the dock with rating, fault name, fix and next action.
  - Error Codex: two-column grid of eight fault cards with logged/unseen state, symptom and fix.
  - Daily Alert: same editor in daily mode with date key and BACK TO TITLE flow.
  - Settings: sound toggle, saved progress summary, two-tap erase within three seconds, about card, how-a-page-comes-back card.
- Heartbeat trace is drawn procedurally on title and settings. Background grid and glow are drawn procedurally on every screen.

## 6. Audio

All audio is synthesized at runtime into 16-bit mono 22050 Hz AudioStreamWAV buffers; no audio files are shipped. Tones exist for click, selection, error, alarm and success. Sound is optional and toggled in Settings. The audio player is created in `_ready` and never touches the network.

## 7. Save structure

Local file `user://one_space_save.json`, JSON dictionary:
- solved: map of campaign index to true
- ratings: map of campaign index to ONE-LINE FIX or RESTORED
- daily: map of ISO date (YYYY-MM-DD) to rating
- seen: map of fault id to true
- settings.sound: bool (default true)
- current: last campaign index opened

The save is written after each solve, each archive opened, each sound toggle and erase. No account, analytics or network is used.

## 8. Accessibility and readability

- Token hit rects add 3 px padding around every token and the line is 20 px high, giving generous touch targets at 360 px width.
- State is never conveyed by colour alone: selection is a box plus line number highlight, validator adds a left red bar and a written diagnostic, status is written UNPATCHED/RESTORED, and misses are counted numerically.
- All code uses a 31-character maximum line length, so no horizontal scrolling or truncation is required at 360x640, 360x780 or 480x640.
- Sound is optional; the entire game is playable silently.

## 9. Safety, originality and compliance

- Every configuration, service, team, region and pager alert is original fiction. No real company, service, person, trademark, flag or incident is named.
- No attacks, exploits or intrusion methods are described; only ordinary JSON syntax mistakes are repaired.
- No violence, gore, self-harm, political content, gambling, user-generated content, accounts, ads, subscriptions or in-app purchases.
- App Privacy: Data Not Collected. Language: English only. Minimum iOS 16.0, built with Godot 4.8 and archived with the Xcode 27 / iOS 27 SDK workflow. Supply excludes mainland China and opens the remaining 174 territories.

## 10. Acceptance evidence (local, 2026-12-29)

- Rule tests: `tests/test_rules.gd`, 3,564 checks, 0 fails. Covers all 80 archives, 366 daily keys, 8 fault types, chapter totals, wrong token/wrong option rejection, solved freeze, validator, ratings, active token substitution, JSON parse of repaired files, uniqueness of repaired configs and progress helpers.
- UI smoke: `tests/smoke_ui.gd`, 296 checks, 0 fails. Covers boot, begin, wrong token and option, misses, validator, solve, save read-back, next archive, shift navigation, rating upgrade, codex, settings, sound toggle, two-tap erase, daily persistence and a full 80-archive sweep.
- Capture: `scripts/capture_shots.gd` produced 14 PNGs at each of 360x640, 360x780 and 480x640, with pointer-hit token selection and solve verified at every resolution (`pointer_ok=true`).
- Store frames: 8 iPhone 1320x2868 + 6 iPad 2064x2752 composed from tall/wide captures; visually inspected at production size.
- Pages: index.html, privacy.html, support.html pass `tools/check_pages.py` including ASCII-only guard, no scripts, no external URLs, 8 gallery shots and contact links.
- Icon: 1024x1024 opaque RGB, drawn procedurally.

## 11. Known trade-offs and next steps

- The Codex ships 8 fault types, the full breadth specified for Book 04. No additional "rollback" item was added because misses never alter the file; adding a consumable rollback would be fake depth. The validator is the single assistance tool and has a clear rating cost.
- Campaign difficulty comes from nesting depth, line count and fault subtlety rather than timers. If telemetry after launch shows a spike of validator use in Shift 5/6, the next content pass should add one more intermediate archive per shift before Recovery.
- Every archive contains exactly one corrupted token. Multi-fault files were deliberately left for a possible Volume III variant rather than diluting the one-line promise.

## 12. Retrospective (2026-12-29, submission time)

This retrospective is written before App Store review; only local, CI and App Store Connect read-back facts are recorded. No user analytics, retention or conversion data exist yet because the app has not shipped.

### What worked
- Starting from the Book 03 checklist, the generator writes strict-JSON-validated archives and tests the wrong-token, wrong-option, validator, one-line and restored paths on every one of the 80 files (3,564 checks, 0 fails). UI smoke is 296 checks, 0 fails.
- All three screenshot resolutions were produced before composing store frames, so the first local compose and page validation succeeded without the missing-directory failure seen in Book 03. The first CI run (`52464084336`) was green.
- The UI uses one procedural draw pass and a single buttons/token_rect map. Pointer-path screenshot capture verified both token hit rects and option buttons at every resolution (`pointer_ok=true`).
- Text was kept to 31 characters per code line; the editor remains readable without wrapping at 360 px. Non-ASCII content is blocked by the page/asset gate.
- The archive workflow was written with a `concurrency` group before the first dispatch; run `52465388655` got a runner and passed on `xcode-27` on the first attempt. Build 1 reached `VALID` and was bound to version 1.0 on the first try.
- Keeping `whatsNew` out of the initial version-localization PATCH avoided the Book 03 409 failure: description (2,306), keywords (82), promotional text (166), support URL and marketing URL all read back correct.

### What hurt and the concrete fix
- Even after build 1 was bound, PATCH `whatsNew` on version 1.0 returned `409 STATE_ERROR: Attribute 'whatsNew' cannot be edited at this time`. Submission succeeded without it and the field stays empty. Next book: treat `whatsNew` as optional for a first 1.0 release; do not block submission on it, and if a "what's new" text is desired, check whether it must be written after the version leaves `PREPARE_FOR_SUBMISSION`.
- GitHub Pages root and support URLs occasionally timed out on first read while Pages was still propagating, then returned 200. Next book: probe each URL three times and report 404 only after a real HTTP response, never after a transient TLS/timeout error.
- GitHub Actions artifact download through the API returns 302 and drops the Authorization header on redirect, giving 403 with plain urllib. Next book: download with `curl.exe -sSL --config -` using a header config on stdin, or use the artifact API with `-L`.
- The setting screenshot's small `DAILY ALERTS` text appears as 0 while UI smoke and the recording driver report daily progress 1 after solving the daily file. The submitted build is unaffected; next book verify every progress caption from the same saved state at capture time.
- Prompt asked for a 9+ age target, but the truthful content questionnaire produced 4+ and that is what was submitted. Record actual questionnaire output, not the plan value.
- The recording driver calls the game's own UI methods (`_on_button`, `_tap_token`, `_choose_option`) rather than raw OS touches; pointer hit-testing remains covered by UI smoke and capture.

### Facts to carry forward
- App `6853492484`, bundle `com.lixing.compileerrorsonespace`, SKU `onespace-ios-001`, name `Compile Errors: One Space`, subtitle `Find the Broken Token`.
- Submitted version 1.0 `8c534310-c734-4179-8d5e-cb4ca94c9b02`; build 1 `8672ebce-c0f8-4006-8783-e4905a38a95b` (`VALID`, min iOS 16.0, `usesNonExemptEncryption=False`), bound to the version.
- Submission `91d22ee4-8378-4c8b-b81a-b076e555f746` entered `WAITING_FOR_REVIEW` at `2026-12-29T06:48:14.95Z`; item `OTFkMjJlZTQtODM3OC00YzhiLWI4MWEtYjA3NmU1NTVmNzQ2fDZ8ODk5MTk2NTU2`.
- Repository `lm203688/one-space`, initial commit `10e33a49e04ec5a83a61d99f1659f4355c79ca74`; Pages root, privacy and support HTTP 200; CI run `52464084336` success; Pages build run `52464079199` success.
- Store: 8 iPhone 1320x2868 + 6 iPad 2064x2752 screenshots all `COMPLETE`; USD 3.99; GAMES / GAMES_PUZZLE / GAMES_BOARD; 4+; copyright `2026 Xing Li`; App Privacy published as Data Not Collected; availability 174 of 175 territories with mainland China off.
- Archive workflow `followdeck-ios/.github/workflows/onespace-ios-archive.yml`, run `52465388655` success on `xcode-27`.
- Review recording: `onespace-1.0-review-recording.mp4`, 720x1280, 20 fps, H.264, 76.40 s, 1,518,515 bytes, MD5 `9df506e4be5d2d44c977f33b61784466`; ASC attachment `95e3edd9-8db5-4b25-b788-b0e0f2774922` `COMPLETE`; review notes 3,156 chars including the recording section.

### Acceptance thresholds inherited for Book 05 (Three Pages)
1. Rule tests >= 1,000 checks and 0 fails; UI smoke covers every button and transition, including every progress caption shown on screen.
2. Three-resolution captures in CI before store composition, with pointer hit-test `ok=true` and no clipped captions; composer fails clearly if any directory is short.
3. English-only ASCII gate across scripts, data, pages and tools; 8 gallery shots; 14 store frames measured for overflow at production size.
4. Metadata PATCH split into narrow groups; never include `whatsNew` pre-submission; read back every field and price; Pages root/privacy/support probed until a real HTTP status, all 200; Data Not Collected published; 174 territories with mainland China off; price per plan; age rating set from the truthful questionnaire.
5. Archive workflow includes `concurrency`; if no runner within ~8 minutes re-dispatch once; verify a single successful build upload, `VALID` and bound before recording and notes.
6. Review recording trimmed to content (no leading/trailing black), `COMPLETE`, notes under 4,000 chars including recording section; submission `WAITING_FOR_REVIEW`.
7. On `READY_FOR_SALE`, run the Windows local backup to `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\` for the new book (source, captures, store frames, metadata, pages, release artifacts; exclude `.git`, `.godot`, build caches and all credentials) and update `备份清单.md` / `备份校验.json`.
