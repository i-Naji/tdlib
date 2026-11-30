import 'dart:js_interop';

/// The tdweb client the page loads from `tdlib.js` (`window.tdlib.default`).
@JS('tdlib.default')
extension type TdWebPlatform._(JSObject _) implements JSObject {
  external TdWebPlatform();

  /// Loads the TDLib module. [mode] was tdweb's `wasm` / `asmjs` switch;
  /// builds from tool/build_tdweb.sh are wasm only and ignore it.
  external JSPromise<JSAny?> init([JSString? mode]);

  @JS('td_create')
  external int tdCreate();

  @JS('td_send')
  external void tdSend(int clientId, String query);

  @JS('td_execute')
  external String? tdExecute(String query);

  @JS('td_receive')
  external String? tdReceive();

  /// Seconds until TDLib next needs `td_receive`; may be fractional.
  @JS('td_get_timeout')
  external double tdGetTimeout();

  /// tdweb's persistent directory (IndexedDB), for `database_directory`.
  @JS('database_directory')
  external String? get databaseDirectory;

  /// tdweb's directory for downloaded files, for `files_directory`.
  @JS('files_directory')
  external String? get filesDirectory;
}
