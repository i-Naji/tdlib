# tdlib (Flutter plugin)

Flutter FFI plugin binding TDLib's JSON interface (`td_json_client.h`), published
on pub.dev as `tdlib`. The package version tracks the TDLib version it bundles
(`1.8.70` = TDLib 1.8.70, commit `c8828d50f`). It ships a generated, typed Dart API
for every TL object and function, a runtime that owns the single `td_receive`
loop, and a build hook that downloads the native `libtdjson` per platform.
Android, iOS, macOS, Linux, Windows and web are supported.

Read `.claude/skills/tdlib-flutter/SKILL.md` for the long version of everything
below. Machine roles and the two-clone git rules come from the global `machines`
skill.

## Repo layout

| Path | What |
|---|---|
| `lib/td_runtime.dart`, `lib/src/runtime/` | `TdRuntime` / `TdClient`: receive isolate, `@extra` routing, typed `invoke`; `td_lifecycle.dart` ties online/offline to the app lifecycle |
| `lib/td_client.dart`, `lib/src/tdclient/` | Low-level 1.x API (`tdCreate`, `tdSend`, `tdReceive`, `tdExecute`), `@Native` FFI bindings in `tdjson_bindings.dart`, native/web platform interfaces |
| `lib/td_api.dart`, `lib/src/tdapi/` | **Generated.** 2299 objects + 1099 functions from `data/td_api.tl`. Never hand-edit; run the generator |
| `data/td_api.tl` | TDLib TL schema the API is generated from; `data/web_pkg/` is the tdweb (wasm) build for Flutter web |
| `generator/` | `generate.dart` + `src/tl_parser.dart` (reads the schema) + `src/dart_emitter.dart` (writes one file per type) |
| `hook/build.dart` | Dart build hook: downloads/extracts/links `libtdjson` for the target and registers it as a code asset |
| `hook/tdjson_sources.json` | Manifest: TDLib version/commits + per-target URL, archive member, SHA-256/sha512 integrity |
| `tool/update_tdlib.dart` | Moves the package to a new TDLib: finds builds, rewrites manifest + schema, regenerates API, adds CHANGELOG section |
| `tool/build_tdweb.sh` | Rebuilds `data/web_pkg` from TDLib sources in Docker (emscripten, ~1 h) |
| `example/` | Minimal app: starts the runtime, shows the authorization state. Has ios/macos/android/linux/windows/web folders |
| `test/` | `receive_worker_test.dart` (pure Dart helpers; needs no native TDLib), `tdlib_test.dart` (empty) |
| `.github/workflows/` | `ci.yml` (gen-diff, analyze, test, Linux example build), `release.yml` (GitHub release per `v*` tag), `update-tdlib.yml` (weekly PR) |

`.pubignore` excludes `data/`, `generator/`, `tool/`, `.github/` from the published package.

## Toolchain

Flutter is managed by **fvm**; `.fvmrc` pins `stable` (3.50.1 / Dart 3.14 at the
time of writing). Use `fvm flutter ...` / `fvm dart ...`, or `just`, which does
that for you. `flutter` is not on PATH by itself on these machines
(`~/fvm/default/bin` has it). `.fvm/` is git-ignored, `.fvmrc` is tracked.

## Everyday commands (`just`)

```
just get            flutter pub get (package + example)
just analyze        flutter analyze
just test           flutter test        (no native library needed)
just format         dart format lib test hook tool generator example/lib
just gen            dart run generator/generate.dart && dart format lib/src/tdapi
just check          what CI does: gen, git diff --exit-code lib/src/tdapi, analyze, test
just example-ios    [device="iPhone 18 Pro"]   laptop
just example-macos                              laptop
just example-android [avd="Pixel_8_API_36"]     mini
just publish-check  dart pub publish --dry-run
```

Set `API_ID` / `API_HASH` in the environment and the `example-*` recipes pass
them as `--dart-define`s so the example can log in.

## Generating the TL bindings

```
dart run generator/generate.dart
dart format lib/src/tdapi
```

Inputs: `data/td_api.tl` and the `tdlib` block of `hook/tdjson_sources.json`
(`version`, `schemaCommit`, `compatibleCommits` become `tdlibVersion`,
`tdlibSchemaCommit`, `tdlibCompatibleCommits` in the generated code). Output:
`lib/src/tdapi/{objects,functions}/*.dart` + `tdapi.dart`. CI fails if the
committed output differs from a fresh run, so always commit the regenerated
files together with a schema change. There is no ffigen: the FFI bindings in
`lib/src/tdclient/tdjson_bindings.dart` are hand-written `@Native` declarations
against `td_json_client.h`, which almost never changes.

Moving to a new TDLib version is `dart run tool/update_tdlib.dart`
(`--version 1.8.x`, `--dry-run`, `--own-builds`; set `GITHUB_TOKEN`). It writes
the manifest, schema, API, `pubspec.yaml` version and CHANGELOG. The weekly
workflow does the same and opens a PR.

## Native TDLib binaries

Nothing is compiled in this repo. `hook/build.dart` runs when an app depending
on the package is built (Flutter >= 3.38) and, per target, downloads the archive
named in `hook/tdjson_sources.json`, verifies the checksum, extracts the member
and registers it as a `DynamicLoadingBundled` code asset:

| Target | Source | Notes |
|---|---|---|
| android-{arm,arm64,ia32,x64} | FaiBah/TDLibAndroidPrebuilt `v<ver>-<commit>-JSON` zip | `libtdjson.so` |
| ios-arm64, iossimulator-{arm64,x64} | Swiftgram/TDLibFramework zip (~370 MB) | `kind: static`: linked into a dylib with Xcode's clang |
| macos-{arm64,x64}, linux-{arm64,x64}, windows-x64 | `@prebuilt-tdlib/*` npm tgz | `kind: fat` would be thinned; current ones are per-arch |

Downloads land in the hooks' shared output directory of the **app** being
built (`<app>/.dart_tool/hooks_runner/shared/tdlib/build/tdjson/<checksum>/{download,extracted/}`,
verified for `example/`), once per TDLib version; `flutter clean` wipes them. Overrides in the app's pubspec:
`hooks.user_defines.tdlib.library_path` (use this file), `.sources` (own
manifest/mirror), `.proxy`. Downloads retry 5x and resume. Web uses
`data/web_pkg` copied into the app's `web/` folder instead.

tdlib is never built on the laptop. If a custom build is ever needed, that is
the Mac mini (macOS host + its Ubuntu VM); `i-Naji/libtdjson` holds the
project's own builds.

## Running the example

- **iOS simulator (laptop)**: `just example-ios` (boots "iPhone 18 Pro", other
  installed: iPhone 18 Pro Max, iPhone 17e, iPhone Air, iPhone Duo). First run
  downloads the ~370 MB TDLibFramework and links it.
- **macOS (laptop)**: `just example-macos` (`flutter run -d macos` in `example/`).
- **Android emulator (mini)**: `just example-android` launches the AVD and runs
  with `-d emulator`. Gradle and anything slow belongs on the mini; the laptop
  also has `Pixel_8_API_36` for a quick look, but do not do Android build work
  there.
- Linux: mini's Ubuntu VM, `flutter build linux` (that is what CI builds).

## TDLib client lifecycle rules

These are TDLib's rules; the runtime enforces them, low-level callers must
follow them by hand.

1. **One receive loop per process.** `td_receive` must never run on two
   threads at once. `TdRuntime` spawns exactly one "TDLib receive" isolate
   that receives for every client and routes events in TDLib's order. Never
   call `tdReceive` yourself while a runtime is running, and never on the UI
   isolate (it blocks).
2. **`@extra` correlates responses.** Every `invoke` sends the request with a
   unique integer `@extra`; the response comes back with the same `@extra` and
   `@client_id` and completes that future (`TdError` -> `TdException`). Events
   without `@extra` are updates and go to `client.updates` / `client.on<T>()`.
   Updates listeners run synchronously in receive order: keep them quick.
3. **Create once, destroy once.** `TdRuntime.start()` is idempotent (returns
   the running instance); `runtime.createClient()` per account; a client is
   closed by `client.close()` (sends `Close`, waits for
   `authorizationStateClosed`) and `runtime.close()` closes all clients then
   stops the isolate. Closed clients throw `TdClientClosedException`. Every
   client must be closed before the process exits. After a hot restart pass
   `staleClientIds` to `start()` so orphaned native clients get closed.
4. `TdRuntime.execute` / `tdExecute` only for functions documented as
   synchronous (`canBeCalledSynchronously`).
5. `start()` checks the bundled library's version against the generated API
   (`tdlibCompatibleCommits`); keep manifest and schema in sync.

## Git: two clones, one repo

Each machine has its own clone (laptop here, mini at `ssh mini`); nothing is
shared over the filesystem. One branch per task; never edit the same branch on
both machines at once; `pull.rebase=true` and `push.autoSetupRemote=true` are
set; merge through `gh pr` reviewed on the laptop; force-push only with
`--force-with-lease`. Do not commit to `master` directly. The example's
`pubspec.lock` is tracked: revert it if `pub get` changed it and that was not
the point of the change.

## Publishing

**Ask before publishing to pub.dev.** `just publish-check` (dry run) is always
fine; `dart pub publish` only with the user's explicit go in that
conversation, from a clean tagged tree whose CI passed. Tags are `v<version>`
and the Release workflow turns them into GitHub releases with the matching
CHANGELOG section.
