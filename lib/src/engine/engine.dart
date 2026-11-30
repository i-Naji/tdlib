/// The engine: [Tdlib] (one per process), [TdClient] (one per account), the
/// raw JSON layer, and the typed layer on top of it.
///
/// Everything here works on TDLib JSON, so an app that never decodes typed
/// objects leaves the generated classes out of its build.
library;

import 'dart:async';
import 'dart:convert';

import '../tdapi/tdapi.dart';
import 'default_transport.dart'
    if (dart.library.ffi) 'ffi_transport.dart'
    if (dart.library.js_interop) 'web_transport.dart'
    show createDefaultTransport;

part 'td_client.dart';
part 'td_event.dart';
part 'td_exceptions.dart';
part 'td_json.dart';
part 'td_transport.dart';
part 'tdlib.dart';
