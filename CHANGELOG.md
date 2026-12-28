## 1.8.71
* Update tdlib to **1.8.71** (`1b9efe84d`), objects +0/−33/~4, functions +0/−25/~2.

## 1.8.72
* Update tdlib to **1.8.72** (`ba53e6aef`), objects +33/−0/~4, functions +25/−0/~2.
* Update the web package to TDLib 1.8.72.
* Web: `close()` could take a minute; it takes about a second now.

## 1.8.71+1
A new engine API, on TDLib 1.8.71.
* `Tdlib` replaces `TdRuntime`. `Tdlib` and `TdClient` work the same on every platform, the web included, through `TdFfiTransport`, `TdwebTransport` or your own `TdTransport`.
* `client.api` has every TDLib function as a method: `await client.api.getMe()`.
* Request parameters TDLib fills in when left out are optional: every `bool` and list, and fields TDLib documents as allowed to be empty, zero or null.
* `client.raw` sends and receives TDLib JSON. `package:tdlib/td_raw.dart` leaves the generated classes out.
* `Tdlib.start(onEvent: ...)` sees every event of every client, in order.
* Typed objects are built in the receive isolate, so the UI isolate only routes events.
* A reply that arrives after its request stopped waiting no longer shows up in `updates`.
* No default timeout: use `.timeout(...)` on the future. `send` keeps nothing. Merging updates is opt-in with `stream.coalesce(...)`.
* `client.updates` is a `Stream<Update>`, and `on<U>()` takes `Update` types.
* `tdlib.execute` replaces the static `TdRuntime.execute`.
* Deprecated: `package:tdlib/td_runtime.dart`, and `tdCreate`, `tdSend`, `tdReceive`, `tdExecute`.
* Web: `tdReceive` returned an empty string when nothing was waiting; it returns null now.

## 1.8.71
* Update tdlib to **1.8.71** (`1b9efe84d`), objects +51/−0/~11, functions +17/−2/~2.
* Update the web package to TDLib 1.8.71.

## 1.8.70
* Update tdlib to **1.8.70** (`c8828d50f`), objects +20/−1/~14, functions +23/−0/~4.
* iOS build is from `23383aef2`, `replyToCallbackQueryWithEphemeralMessage` returns `Ok` there.
* Retry and resume tdjson downloads.
* Update the web package to TDLib 1.8.70.

## 1.8.69
* Update tdlib to **1.8.69** (`027780b87`), objects +30/−1/~15, functions +11/−0/~4.
* Update the web package to TDLib 1.8.69.

## 1.8.68
* Update tdlib to **1.8.68** (`c15d3f5a5`), objects +68/−0/~4, functions +45/−2/~2.
* Desktop builds from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.68.

## 1.8.67
* Update tdlib to **1.8.67** (`d1085f9ce`), objects +25/−1/~10, functions +12/−0/~4.
* Update the web package to TDLib 1.8.67.

## 1.8.66
* Update tdlib to **1.8.66** (`022d60202`), objects +49/−7/~23, functions +11/−2/~4.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.66.

## 1.8.65
* Update tdlib to **1.8.65** (`062f26052`), objects +88/−18/~34, functions +11/−0/~13.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.65.

## 1.8.64
* Update tdlib to **1.8.64** (`49b3bcbb6`), objects +17/−1/~11, functions +15/−1/~7.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.64.

## 1.8.63
* Update tdlib to **1.8.63** (`1677a0c77`), objects +29/−0/~24, functions +14/−0/~7.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.63.

## 1.8.62
* Update tdlib to **1.8.62** (`af0cb1d30`), objects +17/−0/~14, functions +6/−0/~5.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.62.

## 1.8.61
* Update tdlib to **1.8.61** (`6d5090615`), objects +60/−18/~17, functions +4/−2/~8.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.61.

## 1.8.60
* Update tdlib to **1.8.60** (`cb863c160`), objects +5/−1/~1, functions +2/−0/~1.
* Android build from i-Naji/libtdjson.
* Update the web package to TDLib 1.8.60.

## 1.8.59
* Update tdlib to **1.8.59** (`cecbf1296`), objects +15/−0/~11, functions +11/−0/~0.
* Android build from i-Naji/libtdjson.
* Add `tool/build_tdweb.sh`, `data/web_pkg` follows the TDLib version now.

## 1.8.58
* Update tdlib to **1.8.58** (`889bdf060`), objects +14/−0/~2, functions +6/−0/~0.
* Android build from i-Naji/libtdjson.

## 1.8.57
* Update tdlib to **1.8.57** (`f0d04d357`), objects +30/−3/~16, functions +18/−3/~1.
* Android build from i-Naji/libtdjson.
* Bundle tdjson with a build hook, no setup on Android, iOS, macOS, Linux and Windows. Builds are listed in `hook/tdjson_sources.json`.
* Use `@Native` bindings, TDLib works from any isolate.
* Deprecate `tdJsonClient*`, use `tdCreate`, `tdSend` and `tdReceive`.
* **Breaking:** require Flutter 3.38. Remove the Android plugin code and the bundled `.so` files.
* Fix the version check for builds without a commit hash.
* Use `dart:js_interop` on web (works with wasm), drop `js`.

## 1.8.56
* Update tdlib to **1.8.56** (`8fbaf8441`), objects +10/−0/~23, functions +11/−4/~21.

## 1.8.55
* Update tdlib to **1.8.55** (`7d257dcda`), objects +27/−2/~18, functions +11/−0/~1.

## 1.8.54
* Update tdlib to **1.8.54** (`6dca40bda`), objects +3/−0/~3, functions +2/−0/~1.

## 1.8.53
* Update tdlib to **1.8.53** (`bdec6af5d`), objects +25/−0/~11, functions +19/−0/~4.

## 1.8.52
* Update tdlib to **1.8.52** (`4269f54e1`), objects +35/−5/~13, functions +4/−0/~2.

## 1.8.51
* Update tdlib to **1.8.51** (`bb474a201`), objects +16/−1/~5, functions +10/−0/~0.

## 1.8.50
* Update tdlib to **1.8.50** (`e78c346a6`), objects +8/−0/~10, functions +12/−0/~7.

## 1.8.49
* Update tdlib to **1.8.49** (`4a967f7a6`), objects +18/−1/~9, functions +4/−0/~1.

## 1.8.48
* Update tdlib to **1.8.48** (`b8b08b02d`), objects +30/−14/~16, functions +18/−11/~18.

## 1.8.47
* Update tdlib to **1.8.47** (`a03a90470`), objects +19/−5/~6, functions +20/−2/~5.

## 1.8.46
* Update tdlib to **1.8.46** (`207f3be7b`), objects +17/−2/~14, functions +6/−1/~3.

## 1.8.45
* Update tdlib to **1.8.45** (`8e29c4d7d`), objects +5/−0/~2, functions +2/−1/~1.

## 1.8.44
* Update tdlib to **1.8.44** (`28c6f2e9c`), objects +6/−2/~17, functions +5/−2/~10.

## 1.8.43
* Update tdlib to **1.8.43** (`11406d9d6`), objects +4/−0/~1, functions +4/−0/~0.

## 1.8.42
* Update tdlib to **1.8.42** (`ef580cd3d`), objects +28/−2/~15, functions +11/−4/~4.

## 1.8.41
* Update tdlib to **1.8.41** (`5b974c298`), objects +41/−21/~6, functions +8/−0/~1.

## 1.8.40
* Update tdlib to **1.8.40** (`66c475174`), objects +15/−0/~13, functions +8/−0/~5.

## 1.8.39
* Update tdlib to **1.8.39** (`056963e48`), objects +3/−1/~6, functions +0/−0/~1.

## 1.8.38
* Update tdlib to **1.8.38** (`d321984b7`), objects +0/−4/~5, functions +0/−2/~1.

## 1.8.37
* Update tdlib to **1.8.37** (`21e5ce0e9`), objects +19/−1/~4, functions +6/−0/~3.

## 1.8.36
* Update tdlib to **1.8.36** (`87d881071`), objects +31/−18/~22, functions +7/−4/~0.

## 1.8.35
* Update tdlib to **1.8.35** (`8d08b34e2`), objects +17/−0/~12, functions +8/−1/~3.

## 1.8.34
* Update tdlib to **1.8.34** (`1fa2a372a`), objects +16/−1/~12, functions +13/−0/~0.

## 1.8.33
* Update tdlib to **1.8.33** (`cb1649274`), objects +32/−1/~3, functions +1/−1/~0.

## 1.8.32
* Update tdlib to **1.8.32** (`35cfcf5d1`), objects +15/−5/~9, functions +1/−0/~0.

## 1.8.31
* Update tdlib to **1.8.31** (`8f19c751d`), objects +19/−9/~7, functions +15/−4/~1.

## 1.8.30
* Update tdlib to **1.8.30** (`fab354add`), objects +30/−0/~14, functions +11/−1/~7.

## 1.8.29
* Update tdlib to **1.8.29** (`af69dd439`), objects +13/−5/~16, functions +10/−2/~4.

## 1.8.28
* Update tdlib to **1.8.28** (`38d31da77`), objects +27/−4/~8, functions +21/−10/~3.

## 1.8.27
* Update tdlib to **1.8.27** (`efc6bd553`), objects +41/−0/~14, functions +12/−0/~3.

## 1.8.26
* Update tdlib to **1.8.26** (`b3b63bbdc`), objects +21/−0/~5, functions +17/−0/~0.

## 1.8.25
* Update tdlib to **1.8.25** (`d93a99e33`), objects +12/−6/~8, functions +3/−2/~17.

## 1.8.24
* Update tdlib to **1.8.24** (`c5c55092d`), objects +28/−0/~12, functions +20/−0/~7.

## 1.8.23
* Update tdlib to **1.8.23** (`27c3eaeb4`), objects +26/−11/~11, functions +17/−7/~2.

## 1.8.22
* Update tdlib to **1.8.22** (`24893faf7`), objects +22/−1/~10, functions +7/−0/~4.

## 1.8.21
* Update tdlib to **1.8.21** (`3870c29b1`), objects +45/−10/~20, functions +11/−1/~10.
* Add `TdRuntime` (`package:tdlib/td_runtime.dart`): one receive isolate for all clients, typed `invoke`, update streams.
* Remove `EventSubject`, it never worked.
* Add `TdLifecycle` (`package:tdlib/td_lifecycle.dart`), requires Flutter 3.13.

## 1.8.20
* Update tdlib to **1.8.20** (`4ed0b23c9`), objects +5/−2/~5, functions +0/−0/~0.

## 1.8.19
* Update tdlib to **1.8.19** (`2589c3fd4`), objects +17/−0/~9, functions +8/−1/~6.

## 1.8.18
* Update tdlib to **1.8.18** (`100ca72b9`), objects +9/−1/~8, functions +1/−0/~0.

## 1.8.17
* Update tdlib to **1.8.17** (`edc528457`), objects +1/−0/~3, functions +5/−0/~0.

## 1.8.16
* Update tdlib to **1.8.16** (`cde095db6`), objects +33/−1/~5, functions +5/−1/~4.
* Require Dart 3.
* Rewrite the generator with a real `td_api.tl` parser, fixes cut docs and `VectorPathCommandCubicBezierCurve` fields.
* Sealed type families and final classes.
* Decode unknown types to `Undecoded<Family>` instead of empty objects.
* Typed requests: `GetMe extends TdFunction<User>`.
* Decode through `tdObjectFactories`, add `convertMapToObject`.
* Send int64 values as strings, fix lists of int64.
* **Breaking:** `copyWith` takes a function for nullable fields, `() => null` clears one.
* Add `tdlibVersion` and `tdlibSchemaCommit`.

## 1.6.0
* Update Flutter version
* Update tdlib api to **1.8.15**
* Fix web plugin registration
* Compatible android plugin for Flutter v3

## 1.5.9
* Support null safety
* Add Support for IOS, macOs, Windows and Web.
* Update tdlib api to **v1.8.0**
* Change [MethodChannel](https://api.flutter.dev/flutter/services/MethodChannel-class.html) to [ffi](https://docs.flutter.dev/development/platform-integration/c-interop)
* Add `TdPlugin` class, TDLib Library wrapper.
* Change TdClient to functions.
* Now all `TdObject`s are constant.
* Add `copyWith` method to `TdObject`s.
* Remove `extra` from `TdFunction`, and add `extra` parameter to `toJson` method.

## 1.5.0
* Update tdlib api to **v1.7.0**

## 1.4.2
* Stop stream on `destroyClient`.

## 1.4.0
* Update tdlib api to **v1.6.10**

## 1.3.0
* Update tdlib api to **v1.6.8**

## 1.2.2
* Fix call `toJson` for _Null_ parameters (#14)
* Convert mistakenly returned int64 as a string to int (#15, #18)
* Reformat documents style

## 1.2.1
* Update tdlib api to **v1.6.7**
* new `clientEvents` method for `TdClient`, Stream events from the incoming updates and request responses from the TDLib client.

## 1.1.1
* Now getConstructor is not static

## 1.1.0
* Fix typo in generator
* Final step for example issue

## 1.0.4
* Update tdlib api to **v1.6.6**
* Remove `setLogVerbosityLevel` method.
* Add [Generator Script](/generator) that generates **tdapi**

## 1.0.2
* Update tdlib api to **v1.5.1**
* TdClient static methods
* Rollback _client identifier_ for `clientExecute` method

## 1.0.1
* Ignore `NULL` result in TDLib send method (prefer handling by user)
* Rename file names : tdapi.dart => td_api.dart, client.dart => td_client.dart 
* Rename class names : TLObject => TdObject, TLFunction => TdFunction, Client => TdClient
## 1.0.0
* Fix bug in `convertToObject` function
* Pass NULL pointer to `td_json_client_execute` instead of a previously created JSON client.(no required _client identifier_ for `clientExecute` method)

## 0.0.2
* add more description and fix cmake bug
## 0.0.1

* Initial release.
