part of 'engine.dart';

/// Merging of updates that carry a full current value, such as `updateFile`
/// or `updateUserStatus`. The engine itself delivers every event; apply this
/// to the one stream that should see fewer.
extension TdCoalesce<T> on Stream<T> {
  /// Collects events for [window] after the first one arrives, then emits
  /// them in order, keeping only the newest event for each [keyOf] key. An
  /// event whose key is null is always kept.
  ///
  /// ```dart
  /// client.on<UpdateFile>().coalesce((u) => u.file.id).listen(showProgress);
  /// ```
  Stream<T> coalesce(
    Object? Function(T event) keyOf, {
    Duration window = const Duration(milliseconds: 16),
  }) {
    late final StreamController<T> controller;
    StreamSubscription<T>? subscription;
    final buffer = <T?>[];
    final newest = <Object, int>{};
    final skipped = <int>{};
    Timer? timer;

    void flush() {
      timer?.cancel();
      timer = null;
      for (var i = 0; i < buffer.length; i++) {
        if (!skipped.contains(i)) controller.add(buffer[i] as T);
      }
      buffer.clear();
      newest.clear();
      skipped.clear();
    }

    controller = StreamController<T>(
      sync: true,
      onListen: () {
        subscription = listen(
          (event) {
            final key = keyOf(event);
            if (key != null) {
              final previous = newest[key];
              if (previous != null) skipped.add(previous);
              newest[key] = buffer.length;
            }
            buffer.add(event);
            timer ??= Timer(window, flush);
          },
          onError: controller.addError,
          onDone: () {
            flush();
            controller.close();
          },
        );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () {
        timer?.cancel();
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }
}
