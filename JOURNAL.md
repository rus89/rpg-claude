# Project Journal

## 2026-03-11: Code review findings to address later

### Loader duplication (valid, low-severity)
`lib/data/age_loader.dart` and `lib/data/farm_size_loader.dart` are 44 lines of near-identical code. Same parallel-fetch, skip-on-failure, sort, throw-if-all-fail pattern — only type parameters, default sources, and parser differ. Should extract a generic loader function.

### Provider tests test mocked behavior (valid, should fix)
`test/providers/age_provider_test.dart` and `test/providers/farm_size_provider_test.dart` override `build()` with hardcoded data, then assert the hardcoded data comes back. Zero real logic tested — only proves Riverpod's `overrideWith` works. Violates CLAUDE.md rule. These tests should either be deleted or rewritten to test actual loading logic (e.g., with fixture CSV bytes and injected fetch).

### Conditional ref.watch() (not valid)
Feedback claimed conditional `ref.watch()` in `trendovi_screen.dart:85-90` and `mapa_screen.dart:72-79` violates Riverpod rules. This is incorrect — Riverpod re-tracks subscriptions each build cycle (unlike React hooks). Conditional watches are idiomatic and intentional to avoid loading unused datasets.

## 2026-03-04: Fix CSV municipality name edge cases (branch: feature/data-foundation-and-improvements)

### What was done

Fixed 8 CSV municipality names that didn't match GeoJSON equivalents:
- **cleanCsvMunicipality**: Strips " - grad" suffix, splits on "/" takes first part. Handles "Novi Sad - grad", "Niš -grad", "Kragujevac - grad", "Majdanpek/D.Milan44290", "Lu?ani /Gu?a 41302".
- **CSV aliases**: 3 explicit mappings for fundamentally different names: "Ra?a Kragujeva?ka"→Rača, "Surcin"→Surčin, "Petrovac na Mlavi"→Petrovac.
- **canonicalKey()**: Stable normalised grouping key — resolves through GeoJSON when possible, falls back to normalised cleaned name.
- **All 4 screens updated**: mapa, pregled, opstina detail, trendovi now use `resolver?.canonicalKey()` instead of raw `normaliseSerbianName()` for CSV record matching.
- **allDisplayNames**: Added `.toSet()` to deduplicate alias entries.
- 111 tests pass, analyzer clean.

### Lesson learned

- Alias keys must use the actual CSV form with `?` corruption, not Anglicised versions. `normaliseSerbianName('Raca Kragujevacka')` ≠ `normaliseSerbianName('Ra?a Kragujeva?ka')` because `?` and `c` are different characters.

## 2026-03-04: Data foundation and improvements (branch: feature/data-foundation-and-improvements)

Implementing plan from `tender-sauteeing-shannon.md` — 6 tasks addressing CSV parser, name resolution, screen enhancements, chart fixes, and minor UI fixes. Tasks 1-5 complete, Task 6 (final verification) pending.

### What was done

- **CSV parser rewrite** (`lib/data/csv_parser.dart`): Header-based column mapping instead of hardcoded indices. Supports 8 canonical columns with variant spellings (case-insensitive). Required columns check, optional activeHoldings defaulting to 0.
- **Normaliser fix** (`lib/data/serbian_normalise.dart`): Changed from replacing diacritics with base letters (č→c) to stripping them entirely. Government CSV has `?` replacing not just đ but also č, š, ž, ć. Stripping both diacritics and `?` produces matching keys ("Čačak" and "?a?ak" both → "aak").
- **NameResolver** (`lib/data/name_resolver.dart`): Maps CSV municipality names to canonical GeoJSON names via normalisation. CamelCase splitting for display. `nameResolverProvider` loads GeoJSON asset.
- **Navigation**: GoRouter handles Unicode path parameters natively — manual `Uri.encodeComponent`/`Uri.decodeComponent` caused double-decode crash. Removed both.
- **Pregled enhancements**: Delta indicators on summary cards, activity rate card, permanent bar chart value labels, top 5/bottom 5 municipality rankings.
- **Chart fixes**: `isCurved: false`, proportional date-based x-axis, y-axis labels with K/M abbreviation, bottom labels on detail chart.
- **Mapa**: Explanatory note for 0-count municipalities on overlay tap.
- **O aplikaciji**: Tappable link to RPG dataset page via url_launcher.

### Issues found during testing (Milan flagged)

- Names were resolved in Opštine list but navigation crashed on diacritics — GoRouter double-decode issue
- Milan mentioned "some issues" remaining to discuss in next session — need to pick up Task 6 and address feedback

### Lessons learned

- Government CSV `?` corruption is broader than just đ — affects č, š, ž, ć too. The normaliser must handle all of these uniformly.
- GoRouter decodes `pathParameters` automatically. Never double-decode with `Uri.decodeComponent`.
- When writing a NameResolver, test with names that have the actual data corruption pattern, not just the documented one.
- `fl_chart` y-axis labels can collide with list item text in tests (e.g. "100" appearing twice). Use `findsWidgets` for values that may appear in both chart labels and content.

### Status

- Branch: `feature/data-foundation-and-improvements` (7 commits ahead of main)
- 93 tests pass, analyzer clean
- Tasks 1-5 complete, Task 6 (final verification) pending
- Milan has issues to discuss in next session

## 2026-03-03: Visual redesign (branch: feature/visual-redesign)

Implemented full visual redesign across all screens. 11 tasks from `docs/plans/2026-03-03-visual-redesign.md`, executed via executing-plans skill in 4 batches.

### What was done

- **Centralised theme** (`lib/theme.dart`): All design tokens in one file — olive green primary (`#5C7A45`), warm cream background (`#F5F2EC`), app bar, card, nav bar, chip, input, and text themes.
- **`cardDecoration`** helper: `BoxDecoration` with 12px radius and custom shadow (black @ 6%, blur 8, offset 0,2) since `CardTheme` doesn't support custom box shadows.
- **Screen updates**: Pregled (DecoratedBox cards, theme typography), Opštine (theme search field, ListView.separated), Opština detail (theme headings), Trendovi (theme dropdown, styled chips), O aplikaciji (icon cards replacing plain sections), Mapa (bottom sheet overlay with org form breakdown), Loading (theme error color).

### Code review fixes

Three items caught in review that the plan missed:
1. Shell test ABOUTME overpromised — said "verifies active/inactive icon appearance" but only checked `isNotNull`. Fixed to match actual coverage.
2. `cardDecoration` test didn't pin shadow values — only checked existence, not the specific color/blur/offset. Pinned all three.
3. `_TabGuide` still had hardcoded `TextStyle(fontWeight: FontWeight.bold)` — inconsistent with the redesign goal. Fixed to use `titleMedium`.

### Lessons learned

- Pre-commit formatter hook updates staged files but not the working tree. Run `git checkout -- <files>` after commits to stay in sync, or the drift accumulates.
- When overlay shows a count that also appears in a breakdown table (same number twice), tests need `findsNWidgets(2)` not `findsOneWidget`. Single-record fixtures make total and per-row values identical.
- ABOUTME comments should describe what code *actually does*, not what was *intended*. Easy to copy aspirational descriptions from plans.

## 2026-02-27: Completed Tasks 10-14 + bug fixes

### Bug fixes

**Router redirect on error (commit 0465a8f):** The GoRouter redirect used `isLoading` to decide when to leave the loading screen. `isLoading` is false for both `AsyncData` and `AsyncError`, so on fetch failure the user was immediately redirected to `/pregled` and never saw the retry button. Fixed by using `hasValue` instead — only redirect when data has actually loaded.

**Resilient CSV loading (commit b87336a):** `DataLoader.loadAll` used `Future.wait` which fails fast — one broken URL (404) killed the entire load. Changed to catch per-source errors and skip them, only throwing if ALL sources fail. Made `sources` and `fetchBytes` injectable for testability.

**Test CSV fixture (commit 3ee00e8):** Reviewer found that `_csvContent` in data_loader_test had 7 columns but `CsvParser` requires 8 (missing org form label at index 5). Every data row was silently skipped, producing empty snapshots. Tests passed by coincidence because they only checked `snapshots.length` and dates, not record contents. Fixed the fixture and added record content assertions.

### Tasks completed

- **Task 10 (Opštine):** Searchable municipality list with detail screen showing org form breakdown and trend line chart. Route `/opstine/:name` added.
- **Task 11 (Trendovi):** Line chart with municipality dropdown and org form filter chips. Used `initialValue` instead of deprecated `value` on `DropdownButtonFormField`.
- **Task 12 (Mapa):** Choropleth map using GADM GeoJSON (Level 2). Renders polygons coloured by active holdings count. GeoJSON `NAME_2` property has no spaces in names (e.g. "MaloCrniće") — normalisation handles this. Map renders immediately with tile layer; polygon layer added conditionally when GeoJSON finishes async loading.
- **Task 13 (O aplikaciji):** Static content with disclaimer, data source credit, and tab guide.
- **Task 14 (Integration test):** End-to-end test on Android — passed. Data loads from data.gov.rs in ~90 seconds.

### Lessons learned

- `AsyncValue.isLoading` is only true during loading — NOT a reliable check for "not yet loaded". Use `hasValue` for "data successfully loaded".
- GADM GeoJSON NAME_2 values have no spaces in compound names. The `_normalise` function strips diacritics but doesn't handle missing spaces — potential matching issue for compound municipality names.
- `rootBundle.loadString` is async; in widget tests the asset won't be available after a single `pump()`. Design screens to render progressively (show map immediately, add polygon layer when GeoJSON loads) rather than blocking on the asset.
- Test fixtures must match the real data format exactly. Silent row-skipping in parsers makes this easy to miss — always assert on record content, not just collection length.
- data.gov.rs URLs can go stale (404). The Aug 2018 CSV was removed at some point. Milan manually fixed the URL.
- Android internet permission: present in debug manifest but not main. Works for `flutter run` but would fail in release builds.

## 2026-02-27: Fix map diacritics and display names (branch: fix/map-diacritics-and-display-names)

### Root cause discovery

Milan reported grey municipalities with diacritics on the map, and glued compound names in the overlay. Initial hypothesis was Unicode decomposed vs precomposed forms — **wrong**. Actual root cause: **CSV files are Windows-1250 encoded**, and the `latin1.decode` fallback was corrupting Serbian diacritics (bytes 0x80–0x9F map differently in Latin-1 vs W-1250).

Additional data quality issue: the government CSV stores đ (d with stroke) as literal `?` character (byte 0x3F). This is baked into the source data.

### Fixes applied

1. **Windows-1250 codec** (`lib/data/windows1250.dart`): 256-entry byte→Unicode lookup table. No external dependency needed.
2. **CSV parser**: Changed encoding fallback from `latin1.decode` to `windows1250Decode`.
3. **Normaliser**: Changed đ handling from đ→dj to stripping both đ and ?, so GeoJSON names (with đ) match CSV names (with ?).
4. **Map overlay**: Use `displayName()` to split CamelCase GeoJSON names (e.g. "NovaVaroš" → "Nova Varoš") for display. Keep raw GeoJSON name for normalised count lookup.

### Regression and fix

First overlay approach built a `displayNameByNormalised` map from CSV names and stored the normalised key in `_tappedMunicipality`. This broke badly — GeoJSON and CSV use different naming conventions for many municipalities (e.g. GeoJSON "Niš" vs CSV "Niš -grad"), so the lookup failed and the overlay showed raw normalised keys like "nis" with count 0. Reverted to storing the raw GeoJSON name and using a simple CamelCase splitter for display instead.

### Lessons learned

- Government CSV data from data.gov.rs uses Windows-1250, NOT UTF-8 or Latin-1. Always check raw byte values when debugging encoding issues.
- `latin1.decode` maps bytes 0x80–0x9F to C1 control characters which are invisible in text rendering — makes the corruption hard to spot visually.
- đ (U+0111) has no canonical Unicode decomposition, unlike č/š/ž/ć. NFD decomposition approach wouldn't have helped for đ anyway.
- CORS works fine for data.gov.rs from web (tested with `flutter run -d chrome`).
- Don't build cross-source lookup maps unless the sources use consistent naming. GeoJSON and CSV municipality names differ in ways beyond encoding (suffixes like "-grad", different granularity). Use the source that already has what you need for display.
- Test with real data, not just unit test fixtures. The "Niš" regression wasn't caught by tests because the fixtures used matching names.

### Open items

- Internet permission missing from main AndroidManifest.xml — only in debug manifest. Will fail in release builds.
- Tile layer `ClientException` logs in tests are noisy but harmless. Could be suppressed if needed.
- Milan needs to re-test the map on device to verify all municipalities now render with colour.


## 2026-12-01: Publisher links and offline help

Static About/help remains available without RPG data. The router gates data screens while permitting About, so a network failure does not hide source information, feedback, or privacy. Feedback can omit the version when platform metadata is unavailable; its copyable email fallback remains usable. Serbia Open Data's portfolio and privacy links share the rus89.github.io/serbia-open-data-website base. Each overview dataset displays its own snapshot date because their latest available dates may differ.

Flutter checks use the locally verified 3.41.3 SDK and existing committed generated providers; no generation or signing is needed for analysis and tests.

## 2026-12-01: Farm-data guidance

GeoAgro's introduction is independent of dataset loading, so an unavailable data source cannot hide onboarding or About replay. Completion and skip share the existing onboarding preference. Contextual hints use stable screen identifiers, including one shared identifier for all municipality detail pages, and screen help remains available after dismissal. Replaying the introduction restores dismissed hints. The screenshot integration seeds real preferences before normal startup so marketing captures remain focused on data screens.

Inline guidance uses short actions and occupies at most 40% of the available screen height, with scrolling for enlarged text. Detailed explanations remain in screen help; its title and body scroll together so help and dismissal controls stay usable on short landscape displays.

## 2026-12-01: About identity

GeoAgro's About header follows Udahni's centered identity: its existing 80-pixel app icon, app name, Serbia Open Data publisher, app-specific description, and package version including build number. Information cards remain ahead of actions and the guide. The launcher icon is also a bundled Flutter asset so the same identity appears inside the app.

## 2026-12-01: About replay action

About ends with the introduction replay action, directly after privacy. The introduction contains the tab walkthrough, so About does not repeat static tab descriptions. Publisher, rating, feedback, privacy, and replay share one action card to keep their styling and accessibility consistent.

## 2026-12-01: App-family introduction layout

GeoAgro follows Udahni's full-screen introduction layout: centered 80-pixel icons, bold headings, animated progress dots, and the Preskoči / Dalje / Počni footer. It keeps its olive and cream theme and introduces its own four data tabs. Date differences and missing values are explained on the relevant cards. Swiping supports backward navigation; card content scrolls for larger text. About replay finishes at the overview, with normal data-loading redirects still applied.

## 2026-12-01: App-family visual roles

Milan chose Udahni as the app-family style reference while retaining GeoAgro's olive, cream, and amber identity. Shared roles use the Android Material font, surface toolbars with start-aligned 22-pixel medium titles, 16-pixel section titles, 16/14-pixel body text, and supporting labels of at least 12 pixels. Navigation distinguishes selected destinations with a tonal indicator, color, and weight. About's centered identity uses an opaque primary-tinted-to-surface gradient; data cards and charts retain their own information structure.

## 2026-12-01: Organization category readability

The seven organization names do not fit side by side on a phone, and splitting them at the first space hides their meaning. Compact overview layouts pair each full category with its count and a proportional bar. Wide layouts wrap complete captions and reserve their measured scaled-text height. Municipality details already pair full category names and counts in a list.

A separate enlarged-text limitation remains in the farm-size legend: its unbounded label rows can overflow at 200% text on a 411-pixel phone. Organization-category regression tests isolate secondary datasets so their assertions target the affected layout.
