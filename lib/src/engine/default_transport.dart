import 'engine.dart';

/// The default transport on this platform: none here.
TdTransport createDefaultTransport() => throw UnsupportedError(
  'TDLib has no built-in transport on this platform; pass one to Tdlib.start',
);
