/// Outcome of submitting the Authorization field.
enum AuthorizationInputResult {
  /// A new value replaced the session value.
  applied,

  /// Blank input while a value exists: the existing value is kept.
  keptExisting,

  /// Blank input with no existing value.
  emptyRejected,

  /// Input contains internal spaces or line breaks.
  whitespaceRejected,
}

/// Holds the user-entered CWA Authorization for this app run only.
///
/// Never persisted, never logged and never included in [toString].
class AuthorizationSession {
  String? _value;

  bool get hasValue => _value != null;

  /// The raw value, for building official API requests only.
  String? get value => _value;

  AuthorizationInputResult submit(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return hasValue
          ? AuthorizationInputResult.keptExisting
          : AuthorizationInputResult.emptyRejected;
    }
    if (RegExp(r'\s').hasMatch(trimmed)) {
      return AuthorizationInputResult.whitespaceRejected;
    }
    _value = trimmed;
    return AuthorizationInputResult.applied;
  }

  void clear() => _value = null;

  /// Field error text for a rejected submit, or null when accepted.
  static String? messageFor(AuthorizationInputResult result) =>
      switch (result) {
        AuthorizationInputResult.emptyRejected =>
          '請輸入 Authorization，或關閉視窗繼續瀏覽示範',
        AuthorizationInputResult.whitespaceRejected => '授權碼中不可包含空白或換行，請檢查後再試',
        _ => null,
      };

  @override
  String toString() => 'AuthorizationSession(hasValue: $hasValue)';
}
