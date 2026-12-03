/// TDLib as JSON, without the generated classes: for libraries that build
/// their own models, and for custom transports.
///
/// ```dart
/// import 'package:tdlib/td_raw.dart';
///
/// final tdlib = await Tdlib.start();
/// final client = tdlib.createClient();
/// client.raw.updates.listen((update) => print(update.type));
/// final me = await client.raw.invoke({'@type': 'getMe'});
/// ```
library;

export 'src/engine/engine.dart'
    show
        TdClient,
        TdClientClosedException,
        TdClientRaw,
        TdCoalesce,
        TdEvent,
        TdEventDemand,
        TdJson,
        TdJsonRead,
        TdTransport,
        TdTransportException,
        TdVersionMismatchException,
        Tdlib,
        TdlibRaw;
export 'src/engine/ffi_transport_stub.dart'
    if (dart.library.ffi) 'src/engine/ffi_transport.dart'
    show TdFfiTransport;
export 'src/engine/web_transport_stub.dart'
    if (dart.library.js_interop) 'src/engine/web_transport.dart'
    show TdwebTransport;
