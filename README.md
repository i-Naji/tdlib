# TDLib

#### Flutter [Plugin](https://pub.dev/packages/tdlib) for [TDLib (Telegram Database Library)](https://github.com/tdlib/td/tree/1b9efe84d6e9a2e2f6eadeeea32b0726d2b8c25d) v1.8.71

Telegram Tdlib is a complete library for creating telegram clients, it also has a simple tdjson ready-to-use library to ease the integration with different programming languages and platforms.<br>
This plugin is a complete tdlib-tdjson binding package to help you create your own Telegram clients.

See the [example](example/lib/main.dart) for a sample app.

## Installation
[Install](https://pub.dev/packages/tdlib/versions/1.8.71+1/install) the plugin by running the following command from the project root:
```
flutter pub add tdlib
```
Needs Flutter 3.38 or newer. The tdjson library for Android, iOS, macOS, Linux and Windows is downloaded and bundled by the package's [build hook](https://dart.dev/tools/hooks), builds are listed in [hook/tdjson_sources.json](hook/tdjson_sources.json).

To use your own tdjson build, set its path in your app's `pubspec.yaml`:
```yaml
hooks:
  user_defines:
    tdlib:
      library_path: path/to/libtdjson.so
```
### Web
- Copy all files in [data/web_pkg](/data/web_pkg/) to `web` folder in your project.
- Point `tdlib.js` file in `index.html`:
  ```html
  <!--add this between the <body> tags -->
  <script src="/tdlib.js" type="application/javascript"></script>
  ```
- `Tdlib.start()` loads it. Pass `TdwebTransport`'s `databaseDirectory` and `filesDirectory` to `setTdlibParameters`; tdweb keeps the database in IndexedDB.
- `tool/build_tdweb.sh` rebuilds `data/web_pkg` from TDLib sources (needs Docker).

## Usage
```dart
import 'package:tdlib/tdlib.dart' as td;

final tdlib = await td.Tdlib.start(); // one per process, checks the TDLib version
final client = tdlib.createClient(); // one per account

client.authorizationStates.listen((state) {}); // current state first
client.updates.listen((update) {}); // every update, in TDLib's order
client.on<td.UpdateNewMessage>().listen((u) {});

final me = await client.api.getMe(); // every TDLib function, throws TdException
final chat = await client.invoke(const td.GetChat(chatId: 1)); // the same with a request object
client.send(const td.SetOption(name: 'online', value: td.OptionValueBoolean(value: true))); // reply not kept

final level = tdlib.execute(const td.GetLogVerbosityLevel()); // synchronous requests
await tdlib.close(); // closes every client
```
Optional, ties TDLib to the app lifecycle (online status, resume, quit):
```dart
import 'package:tdlib/td_lifecycle.dart';

TdLifecycle(tdlib);
```
### Raw JSON
For libraries with their own models. `td_raw.dart` leaves the generated classes out.
```dart
import 'package:tdlib/td_raw.dart';

final tdlib = await Tdlib.start(onEvent: (event) {}); // every event of every client, in order
final client = tdlib.createClient();
client.raw.updates.listen((update) => print(update.type));
final me = await client.raw.invoke({'@type': 'getMe'}); // TDLib's reply, errors included
```
`Tdlib.start()` uses `TdFfiTransport` on Android, iOS, macOS, Linux and Windows and `TdwebTransport` on the web. Implement `TdTransport` to reach TDLib another way and pass it as `Tdlib.start(transport: ...)`.

[Getting started with TDLib](https://core.telegram.org/tdlib/getting-started)
