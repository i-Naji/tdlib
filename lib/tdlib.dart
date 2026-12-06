/// TDLib for Dart and Flutter, on Android, iOS, macOS, Linux, Windows and
/// the web.
///
/// ```dart
/// import 'package:tdlib/tdlib.dart' as td;
///
/// final tdlib = await td.Tdlib.start();
/// final client = tdlib.createClient();
/// client.on<td.UpdateNewMessage>().listen((u) => print(u.message.id));
/// final me = await client.api.getMe();
/// ```
///
/// Import it with a prefix: TDLib names such as `File` and `Message` collide
/// with `dart:io` and Flutter.
library;

export 'src/engine/engine.dart';
export 'src/engine/ffi_transport_stub.dart'
    if (dart.library.ffi) 'src/engine/ffi_transport.dart'
    show TdFfiTransport;
export 'src/engine/web_transport_stub.dart'
    if (dart.library.js_interop) 'src/engine/web_transport.dart'
    show TdwebTransport;
// Flutter's generated plugin registrant calls TdNativePlugin.registerWith()
// through this library on native platforms.
export 'src/tdclient/platform_interfaces/td_native_plugin.dart'
    show TdNativePlugin;
export 'src/tdapi/methods.dart';
export 'src/tdapi/tdapi.dart';
