part of 'engine.dart';

/// A TDLib object as JSON, the form TDLib sends and accepts.
typedef TdJson = Map<String, dynamic>;

/// Reads TDLib JSON values. TDLib sends int64 values as strings; [integer]
/// accepts both forms. Each read returns null for a missing field or a value
/// of another type.
extension TdJsonRead on TdJson {
  /// The object's TDLib type, e.g. `updateNewMessage`.
  String? get type => str('@type');

  /// A string field.
  String? str(String key) {
    final value = this[key];
    return value is String ? value : null;
  }

  /// An int32, int53 or int64 field.
  int? integer(String key) => switch (this[key]) {
    final int value => value,
    final String value => int.tryParse(value),
    final num value => value.toInt(),
    _ => null,
  };

  /// A double field.
  double? number(String key) {
    final value = this[key];
    return value is num ? value.toDouble() : null;
  }

  /// A Bool field.
  bool? boolean(String key) {
    final value = this[key];
    return value is bool ? value : null;
  }

  /// An object field.
  TdJson? obj(String key) {
    final value = this[key];
    return value is TdJson ? value : null;
  }

  /// A vector of objects.
  List<TdJson>? objects(String key) {
    final value = this[key];
    return value is List ? value.whereType<TdJson>().toList() : null;
  }
}
