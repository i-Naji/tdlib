# Developer tasks for the tdlib Flutter plugin. `just` lists them.
#
# Flutter comes from fvm when the repo is pinned (.fvmrc), plain `flutter`
# otherwise. Set API_ID / API_HASH in the environment to log in from the
# example app (https://my.telegram.org).

set shell := ["bash", "-euo", "pipefail", "-c"]

flutter := if path_exists(".fvmrc") == "true" { "fvm flutter" } else { "flutter" }
dart := if path_exists(".fvmrc") == "true" { "fvm dart" } else { "dart" }
defines := if env("API_ID", "") == "" { "" } else { "--dart-define=API_ID=" + env("API_ID", "") + " --dart-define=API_HASH=" + env("API_HASH", "") }

default:
    @just --list --unsorted

# Fetch dependencies for the package and the example
get:
    {{flutter}} pub get

# Static analysis (package, hook, tool, generator and example)
analyze:
    {{flutter}} analyze

# Unit tests. They need no native TDLib library (pure Dart helpers only).
test:
    {{flutter}} test

# Format every Dart source
format:
    {{dart}} format lib test hook tool generator example/lib

# Regenerate lib/src/tdapi from data/td_api.tl (+ hook/tdjson_sources.json)
gen:
    {{dart}} run generator/generate.dart
    {{dart}} format lib/src/tdapi

# What CI runs: generated API up to date, analysis, tests
check: gen
    git diff --exit-code -- lib/src/tdapi
    {{dart}} analyze lib test hook tool generator
    {{flutter}} test

# The build hook downloads Swiftgram's TDLibFramework (~370 MB) the first time.

# Run the example on an iOS simulator (laptop)
example-ios device="iPhone 18 Pro":
    xcrun simctl boot "{{device}}" 2>/dev/null || true
    open -a Simulator
    cd example && {{flutter}} run -d "{{device}}" {{defines}}

# Run the example as a macOS desktop app (laptop)
example-macos:
    cd example && {{flutter}} run -d macos {{defines}}

# Gradle builds belong on the Mac mini (see CLAUDE.md); the AVD name is one
# that `flutter emulators` lists.

# Run the example on an Android emulator (mini)
example-android avd="Pixel_8_API_36":
    {{flutter}} emulators --launch "{{avd}}"
    cd example && {{flutter}} run -d emulator {{defines}}

# Dry run of pub.dev publishing. Never publish without asking first.
publish-check:
    {{dart}} pub publish --dry-run
