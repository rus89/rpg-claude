# GeoAgro Srbija

## Working with Milan

- Lead with the result or next action. Limit lists to five items, number multi-step work, and report progress during longer tasks. Use concrete time estimates when needed. Distinguish what you verified from what remains uncertain.
- Carry clear requests through their necessary follow-ups. Resolve routine, reversible choices yourself. Ask one focused question when the answer changes the outcome. Discuss major rewrites, breaking changes and new dependencies first. Confirm destructive actions.
- Run `scripts/git-check.sh start` before editing to inspect the branch, worktree and staged changes. Preserve existing work and keep task changes on a task branch. Follow local conventions, investigate the cause of bugs, and make the smallest effective change.
- Run the applicable checks and report what passed. Commit the task changes, run Git hooks normally, merge through the repository’s usual process and run `scripts/git-check.sh finish <commit-id>` to verify the merged commit on freshly fetched `origin/main`.
- Ask delegated agents to read this repository’s `AGENTS.md`. Reuse the existing harness. Superpowers and ECC are opt-in references. Ask Milan before adding hooks, MCP servers or installers.

## Git hooks

From the app root, run `flutter pub get` and enable the tracked hook once per clone with `git config --local core.hooksPath .githooks`. If you already use a custom hooks directory, integrate [.githooks/pre-commit](.githooks/pre-commit) with it before switching. Run `git hook run pre-commit` to verify setup.

Every commit checks staged Dart formatting without changing the index or working files, then runs `flutter analyze --no-pub` and `flutter test --no-pub` on the working tree. Run `flutter pub get` again after dependency changes. Claude’s project hooks use Node.js and jq. They check Git hook setup at startup, format edited Dart files, and run an individual matching unit or widget test when present. Submitting a prompt starts no Flutter commands. Keep machine-specific Claude hooks and permissions in `.claude/settings.local.json`. Run `./scripts/test-hooks.sh` when changing hook behavior.

## Dart and Flutter MCP

Use the project’s `dart` MCP server in a trusted checkout. Put the Dart executable from your Flutter SDK on the agent’s PATH and open a new agent session after checkout. To inspect a running debug app, use `flutter --print-dtd run -d <device-id>` or `flutter --print-dtd attach -d <device-id> --app-id <package-id>`. Connect MCP to the Dart Tooling Daemon URI printed by Flutter. Use the MCP tools for live widget trees and runtime errors.

## Agent skills

- After each app change, follow [Android emulator review](.agents/skills/android-emulator-review/SKILL.md) to rebuild, open the changed screen on a visible emulator, verify it is in the foreground and leave it running for Milan. Use a separate emulator per changed app when available.
- When reviewing supplied findings, use [Review findings](.agents/skills/review-findings/SKILL.md) to check each claim against the code and report the evidence.

## App and commands

GeoAgro visualizes Serbian farm statistics by municipality. Riverpod providers load and parse public CSV data, and GoRouter handles navigation. See the [README](README.md#architecture) for the data flow.

Run `flutter pub get` to set up. After changing generated provider definitions, run `dart run build_runner build`. Launch with `flutter run`. Run `flutter analyze` and `flutter test` before committing or declaring the task complete.

## Project development conventions

- Start features and bug fixes with a failing test, implement the smallest passing change, then refactor with tests green. Exercise real behavior and capture expected error output in tests. Keep failing tests in place while investigating them.
- Use domain names and the surrounding code style. Begin handwritten code files with two `ABOUTME:` comment lines explaining their purpose. Preserve accurate comments and use the formatter for whitespace changes. Get Milan’s approval before adding backward-compatibility behavior.
- Read [JOURNAL.md](JOURNAL.md) for relevant decisions at the start of work. Append durable findings and their rationale. Use the agent’s task list to track open work and confirm with Milan before dropping a task.

## Tests, memory and releases

- Use real data and APIs for end-to-end tests. Read current branch, file and check status from Git, the filesystem and fresh runs.
- For an Android release, follow [the Play checklist](docs/play_store.md) and use `./scripts/build-release.sh` for the signed bundle. When bumping `pubspec.yaml` for a build, tag the commit containing that version with `v<version>`, including the build number.

## Serbian Google Play listing

For title or short-description work, follow the [store listing workflow](docs/play_store.md#store-listing-play-console). Record the app’s commit before editing `aso/sr.json`. From the companion `serbia-open-data-website` checkout, run the checker with this app’s absolute checkout or worktree path.

```sh
./scripts/aso check geoagro --app-dir /path/to/app --locale sr --base REF --fields title
./scripts/aso verify-live geoagro --app-dir /path/to/app --locale sr --country RS
```

Use the recorded commit for `REF` and the requested fields for `--fields`. A draft is ready once the check passes and the exact copy diff has been reviewed. Publish only when requested. Record the dated Play Console baseline before publication and verify the requested fields on the public Serbian storefront afterwards. Pending review or unavailable readback leaves publication unverified. For growth claims, compare Serbian listing visitors and first-time installs over the agreed window.

## Government attribution

Keep `assets/government_sources.json` as the bundled source of the exact About
disclaimer and official dataset links. Keep Serbian full-description copy at
`aso/sr-full-description.txt`, with the same disclaimer in the first paragraph
and every source URL on its own line. Follow [full-description checks](docs/play_store.md#government-attribution-and-full-description-checks):
standalone Flutter checks run offline after dependency setup; the companion
`scripts/aso check-sources` checks the draft, and `verify-live --fields full_description`
checks the public listing only after separately authorized publication.

Run `flutter test --no-pub test/government_disclosure_test.dart` for the focused
build check. It reaches About through the actual app navigation offline and pins
the exact disclaimer and required source destinations independently of the asset.

Android's `checkGovernmentDisclosure` task is required by `preBuild` in debug,
profile, and release modes, and runs the offline listing and reachable-UI tests.
Do not bypass this check when preparing APKs or app bundles.
