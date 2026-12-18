/// Pure JSON helpers shared by the CWA parsers.
library;

import '../../../../api/api.dart';

const CwaApiException invalidData = CwaApiException(CwaErrorKind.invalidData);

/// Returns [raw] as a map or throws invalidData.
Map<String, dynamic> requireMap(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  throw invalidData;
}

/// Returns [raw] as a list or throws invalidData.
List<Object?> requireList(Object? raw) {
  if (raw is List) return raw;
  throw invalidData;
}

/// Returns [raw] as a map or null.
Map<String, dynamic>? optionalMap(Object? raw) =>
    raw is Map<String, dynamic> ? raw : null;

/// Trimmed string or null when [raw] is not a non-empty string.
String? text(Object? raw) {
  if (raw is! String) return null;
  final value = raw.trim();
  return value.isEmpty ? null : value;
}

/// Finite number from a JSON number or a numeric string; null otherwise.
double? number(Object? raw) {
  double? value;
  if (raw is num) {
    value = raw.toDouble();
  } else if (raw is String) {
    final trimmed = raw.trim();
    if (!RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)$').hasMatch(trimmed)) return null;
    value = double.tryParse(trimmed);
  }
  if (value == null || !value.isFinite) return null;
  return value;
}
