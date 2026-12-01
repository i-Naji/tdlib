---
name: tdlib-flutter
description: Operational knowledge for the tdlib Flutter plugin (i-Naji/tdlib) - how the TL schema becomes Dart, how prebuilt libtdjson binaries are fetched by the build hook per platform, the TDLib client lifecycle (single td_receive loop, @extra, close once), running the example on iOS/macOS (laptop) and Android (mini), and the pre-publish checklist for pub.dev. Use when working in the tdlib repo or on code that depends on it. Triggers on "tdlib", "td_json_client", "tdjson", "libtdjson", "TL schema", "td_api.tl", "ffigen", "@Native bindings", "prebuilt", "build hook", "telegram", "TdRuntime", "TdClient", "tdweb", "pub publish".
---

# tdlib Flutter plugin

Flutter FFI plugin for TDLib's JSON interface. Package `tdlib` on pub.dev,
repo `i-Naji/tdlib`, local clones at `~/Projects/flutter/tdlib` on both
machines. Package version == bundled TDLib version (`1.8.70`).

Machine roles and git rules: the global `machines` skill. Release rules: the
global `release` skill (its tdlib section is older than this repo: there is no
ffigen and no download script, see below).

## Architecture in one screen

```
app  ──►  TdRuntime.start()  ──spawns──►  "TDLib receive" isolate
            │  createClient()                 loop: td_receive(timeout)
            │  client.invoke(fn)  ─ td_send(client_id, json+@extra) ─►  libtdjson
            │                                 ◄── events (batched, coalesced)
            └─ routes by @extra -> pending future, else -> client.updates
```

- `lib/td_runtime.dart` (`lib/src/runtime/`): `TdRuntime`, `TdClient`,
  `td_receive_worker.dart` (the only caller of `td_receive`), exceptions.
  `lib/td_lifecycle.dart`: `TdLifecycle(runtime)` sets `online`, handles
  resume/quit.
- `lib/td_client.dart` (`lib/src/tdclient/`): the 1.x low-level API
  (`tdCreate`, `tdSend`, `tdReceive`, `tdExecute`) via `TdPlugin.instance`,
  which is the FFI implementation on native and tdweb on web.
  `tdjson_bindings.dart` holds hand-written `@Native` externs with
  `@DefaultAsset('package:tdlib/src/tdclient/tdjson_bindings.dart')`; the
  build hook registers the library under exactly that asset id, so no
  `DynamicLibrary.open` anywhere. **There is no ffigen config**; if
  `td_json_client.h` changes, edit that file by hand.
- `lib/td_api.dart` (`lib/src/tdapi/`): generated typed API, `TdObject`,
  `TdFunction<R>`, `convertToObject`, `tdlibVersion`, `tdlibSchemaCommit`,
  `tdlibCompatibleCommits`.
- Web: `data/web_pkg/` (tdweb wasm + `tdlib.js`), copied into the app's `web/`
  and loaded by `TdPlugin.initialize()`.

## Generating the TL bindings

```
dart run generator/generate.dart            # defaults below
dart run generator/generate.dart --tl data/td_api.tl --sources hook/tdjson_sources.json --out lib/src/tdapi
dart format lib/src/tdapi
```
(`just gen` does both.) `generator/src/tl_parser.dart` parses classes,
constructors, functions and doc comments from the TL schema;
`generator/src/dart_emitter.dart` writes `objects/<name>.dart`,
`functions/<name>.dart` and `tdapi.dart`. The `tdlib` block of
`hook/tdjson_sources.json` supplies version/commits so the API and the bundled
binaries always describe the same TDLib. Last run: 2299 objects in 225
families, 1099 functions.

Rules:
- Never edit `lib/src/tdapi/` by hand. CI (`.github/workflows/ci.yml`) reruns
  the generator and fails on `git diff -- lib/src/tdapi`.
- A schema bump is done by `dart run tool/update_tdlib.dart` (flags:
  `--version 1.8.x`, `--dry-run`, `--own-builds` to fill gaps from
  `i-Naji/libtdjson`; set `GITHUB_TOKEN`). Exit 3 = already up to date. It
  rewrites `hook/tdjson_sources.json`, `data/td_api.tl`, `data/README.md`,
  `pubspec.yaml` version, prepends a CHANGELOG section ("Update tdlib to
  **x.y.z** (`commit`), objects +a/-b/~c, functions ...") and regenerates.
  The weekly `update-tdlib.yml` workflow runs it and opens PR `update-tdlib`.
- The web package is rebuilt separately with `tool/build_tdweb.sh [commit]`
  (Docker, emscripten/emsdk:3.1.1, ~1 h first time). Run it on the mini
  (Docker lives there), never on the laptop.

## Native binaries: where they come from, where they land

No C++ is compiled in this repo. `hook/build.dart` (packages `hooks` +
`code_assets`) runs inside the **consuming app's** build (Flutter >= 3.38,
Dart >= 3.10):

1. Picks target key `<os>-<arch>` (`android-arm64`, `ios-arm64`,
   `iossimulator-arm64`, `macos-arm64`, `linux-x64`, `windows-x64`, ...).
2. Looks it up in `hook/tdjson_sources.json` (or the manifest named by
   `hooks.user_defines.tdlib.sources`). Missing key -> `UnsupportedError`
   telling you to add one or set `library_path`.
3. Downloads `url` into
   `<app>/.dart_tool/hooks_runner/shared/tdlib/build/tdjson/<checksum-hex>/download`
   (5 retries, resumes partial files, optional `proxy`), verifies `sha256` or
   npm `integrity` (sha512), extracts `member` to `.../extracted/<member>`.
4. `kind: static` (iOS, Swiftgram's TDLibFramework) is linked into a dylib with
   Xcode's clang; `kind: fat` would be thinned with `lipo`; otherwise used as
   is. Registered as a `DynamicLoadingBundled` code asset.

Current sources (1.8.70):

| Targets | Upstream | Archive |
|---|---|---|
| android-arm/arm64/ia32/x64 | github.com/FaiBah/TDLibAndroidPrebuilt release `v1.8.70-c8828d5-JSON` | `tdlib-JSON-<abi>.zip` -> `libs/<abi>/libtdjson.so` |
| ios-arm64, iossimulator-arm64/x64 | github.com/Swiftgram/TDLibFramework `1.8.70-23383aef` | `TDLibFramework.zip` (~370 MB), xcframework slices, static |
| macos-arm64/x64, linux-arm64/x64, windows-x64 | npm `@prebuilt-tdlib/<platform>` `0.1008070.0` | tgz -> `package/libtdjson.{dylib,so}` / `tdjson.dll` |

Note the iOS build is from a different commit (`23383aef2`) than the schema;
`compatibleCommits` lists both and `TdRuntime.start(checkVersion: true)`
accepts either. Own builds for platforms without an upstream release live in
`i-Naji/libtdjson` (desktop in 1.8.68, Android in 1.8.66 and earlier; see CHANGELOG).

Consumer overrides (app `pubspec.yaml`):
```yaml
hooks:
  user_defines:
    tdlib:
      library_path: path/to/libtdjson.so   # skip download
      sources: path/to/sources.json        # own manifest / mirror
      proxy: 127.0.0.1:8080
```

Building TDLib from source is never done on the laptop. If needed: Mac mini
(macOS host for darwin, its Parallels Ubuntu VM for linux, Docker for tdweb).

## Toolchain and commands

fvm manages Flutter; `.fvmrc` pins `stable` (3.50.1 / Dart 3.14). `flutter`
is not on PATH, use `fvm flutter` / `fvm dart` or the `justfile`:

| Recipe | Command | Verified |
|---|---|---|
| `just get` | `fvm flutter pub get` | yes |
| `just analyze` | `fvm flutter analyze` | yes, "No issues found" |
| `just test` | `fvm flutter test` | yes, 2 tests pass, no native lib needed |
| `just format` | `dart format lib test hook tool generator example/lib` | yes, 0 changes |
| `just gen` | generator + format | yes, output identical to committed |
| `just check` | gen + diff + `dart analyze lib test hook tool generator` + test | yes (= CI) |
| `just example-macos` | `cd example && fvm flutter run -d macos` | `flutter build macos --debug` verified, hook downloaded darwin-arm64 |
| `just example-ios [device]` | boot simulator, `flutter run -d "<name>"` | simulators listed (iPhone 18 Pro, 18 Pro Max, 17e, Air, Duo); full run not exercised |
| `just example-android [avd]` | `flutter emulators --launch`, `flutter run -d emulator` | AVD `Pixel_8_API_36` listed; run on the mini |
| `just publish-check` | `dart pub publish --dry-run` | yes, 0 warnings |

`pub get` rewrites the tracked `example/pubspec.lock`; `git checkout --
example/pubspec.lock` unless the lock change is intended.

The example needs `--dart-define=API_ID=... --dart-define=API_HASH=...` to go
past `authorizationStateWaitTdlibParameters`; the `just example-*` recipes
pass `$API_ID` / `$API_HASH` from the environment when set. Without them it
still starts and shows the state, which is enough to prove the native library
loads.

## TDLib client lifecycle rules

TDLib's contract (from `td_json_client.h`), and how the package maps it:

1. **Single receiver.** `td_receive` must not run concurrently on two threads.
   `TdRuntime` owns one receive isolate for all clients; the worker batches
   events and coalesces full-state updates (`updateFile`, `updateUserStatus`,
   `updateConnectionState`) by object id. Never call `tdReceive()` while a
   runtime is running, never on the UI isolate (it blocks up to `timeout`
   seconds). The low-level `tdReceive` buffer is only valid until the next
   `td_receive`/`td_execute` call.
2. **`@extra` correlation.** `invoke` assigns `runtime._nextExtra++`, sends
   `request.toJson(extra)` with thread-safe `td_send`, stores a `_Pending`
   keyed by extra. Responses carry the same `@extra` and `@client_id`;
   `TdError` -> `TdException(error, request)`, wrong type ->
   `TdUnexpectedResponseException`, `defaultTimeout` -> `TimeoutException`
   (TDLib keeps working on it). Events without `@extra` are updates and are
   delivered in receive order to `client.updates` / `client.on<T>()` /
   `client.authorizationStates` (replays the current state first). Listeners
   run synchronously: keep them short.
3. **Create once, destroy once.** `TdRuntime.start()` returns the existing
   instance if already started. `createClient()` -> `td_create_client_id`; a
   client is inert until its first request. `client.close()` sends `Close`
   and awaits `authorizationStateClosed` (15 s default); afterwards `invoke`
   throws `TdClientClosedException` and the database stays on disk.
   `runtime.close()` closes every client, fails pending futures, stops the
   isolate (kills it after 3 s). Every client must be closed before the
   process exits; `TdLifecycle` does it on desktop quit. After a hot restart
   pass the previous `liveClientIds` as `staleClientIds` to `start()` so the
   orphaned native clients are closed.
4. **Synchronous calls** (`TdRuntime.execute`, `tdExecute`) only for functions
   with `canBeCalledSynchronously` (e.g. `GetLogVerbosityLevel`,
   `SetLogVerbosityLevel`, `GetTextEntities`).
5. **Version check.** `start()` compares the native library's version/commit
   with `tdlibVersion` / `tdlibCompatibleCommits`; `checkVersion: false` only
   for a custom build whose schema is known to match.
6. **The example** shows the minimal correct flow: `WidgetsFlutterBinding`,
   `TdRuntime.start()`, `TdLifecycle(runtime)`, one client, listen to
   `authorizationStates`, answer `WaitTdlibParameters` with
   `SetTdlibParameters` using `getApplicationSupportDirectory()`.

## Git

Two independent clones (laptop and mini). One branch per task; never the same
branch on both machines at once; `git pull` rebases; first push needs no
flags; merge via `gh pr` reviewed on the laptop; `--force-with-lease` only.
Never commit to `master`. CI must stay green: `just check` before pushing.

## Pre-publish checklist (ask the user before `dart pub publish`)

1. Clean, up-to-date `master` on **this** machine; CI green on the commit.
2. `pubspec.yaml` `version` == TDLib version being shipped; `README.md`
   mentions the same version twice (title and install link) and
   `data/README.md` the schema commit; `hook/tdjson_sources.json`
   `tdlib.version` matches.
3. `CHANGELOG.md` has a `## <version>` section at the top (the Release
   workflow extracts it as release notes with `awk`).
4. `just check` (generated API in sync, analyze, tests) and `just format`
   show no changes.
5. Platform declarations in `pubspec.yaml` `flutter.plugin.platforms`:
   android, ios, windows, macos, linux use `dartPluginClass: TdNativePlugin`;
   web uses `pluginClass: TdWebPlugin` with `fileName`. Every target in
   `hook/tdjson_sources.json` must have a working download (the Linux example
   build in CI proves one of them end to end).
6. `.pubignore` keeps `data/`, `generator/`, `tool/`, `.github/` out; check
   the dry-run tree does not include `data/web_pkg` (15 MB wasm) and that the
   archive stays around 1 MB.
7. `just publish-check` = `dart pub publish --dry-run`: 0 warnings.
8. Commit, tag `v<version>` (annotated), push commit and tag; the Release
   workflow creates the GitHub release.
9. Only then, and only with the user's explicit go in this conversation:
   `fvm dart pub publish`.
