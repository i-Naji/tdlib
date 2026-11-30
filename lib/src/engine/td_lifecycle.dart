import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';

import 'engine.dart';

/// Connects [Tdlib] to the Flutter app lifecycle.
///
/// * Resumed: starts receiving again if the OS stopped it, and sets
///   TDLib's `online` option for logged-in clients.
/// * Hidden: sets `online` to false. TDLib keeps running for as long as the
///   OS lets a background app run.
/// * Exit requested (desktop): closes every client before the app quits,
///   unless [closeOnExit] is false (e.g. the app hides to a tray instead).
///
/// Create it after `WidgetsFlutterBinding.ensureInitialized()` and keep it
/// for the app's lifetime:
///
/// ```dart
/// final tdlib = await Tdlib.start();
/// TdLifecycle(tdlib);
/// ```
final class TdLifecycle {
  /// Starts following the app lifecycle for [tdlib].
  TdLifecycle(
    this.tdlib, {
    this.closeOnExit = true,
    this.manageOnlineStatus = true,
  }) {
    _listener = AppLifecycleListener(
      onResume: _onResume,
      onHide: _onHide,
      onExitRequested: _onExitRequested,
    );
  }

  /// The TDLib instance being managed.
  final Tdlib tdlib;

  /// Whether to close all clients when the app is asked to quit.
  final bool closeOnExit;

  /// Whether to set TDLib's `online` option with app visibility.
  final bool manageOnlineStatus;

  late final AppLifecycleListener _listener;

  void _onResume() {
    unawaited(tdlib.resume().then((_) => _setOnline(true)));
  }

  void _onHide() => _setOnline(false);

  Future<AppExitResponse> _onExitRequested() async {
    if (closeOnExit) await tdlib.close();
    return AppExitResponse.exit;
  }

  void _setOnline(bool online) {
    if (!manageOnlineStatus) return;
    for (final client in tdlib.clients) {
      if (client.raw.authorizationState?.type != 'authorizationStateReady') {
        continue;
      }
      client.raw.send({
        '@type': 'setOption',
        'name': 'online',
        'value': {'@type': 'optionValueBoolean', 'value': online},
      });
    }
  }

  /// Stops following the lifecycle.
  void dispose() => _listener.dispose();
}
