/// Shared HTTP entry point for the Central Weather Administration (CWA)
/// open data API.
///
/// Every request goes to the official HTTPS datastore endpoint with the
/// user-entered `Authorization` value as a query parameter (as documented by
/// CWA) and `format=JSON`. No credential is stored here. Errors never expose
/// the authorization value or the request URI.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Classified failure of a CWA request.
enum CwaErrorKind { authRejected, rateLimited, server, invalidData, network }

/// A CWA request failure with a user-readable Traditional Chinese message.
///
/// Deliberately carries no URI, query, body or underlying exception text.
class CwaApiException implements Exception {
  const CwaApiException(this.kind, {this.statusCode});

  final CwaErrorKind kind;
  final int? statusCode;

  String get message => switch (kind) {
    CwaErrorKind.authRejected => '授權碼無效或無權存取，請檢查設定',
    CwaErrorKind.rateLimited => '請求過於頻繁，請稍後再試',
    CwaErrorKind.server => '氣象署服務暫時發生錯誤，請稍後再試',
    CwaErrorKind.invalidData => '資料格式不符，暫時無法顯示',
    CwaErrorKind.network => '無法連線，請檢查網路、授權碼或瀏覽器跨來源限制',
  };

  @override
  String toString() =>
      'CwaApiException(${kind.name}'
      '${statusCode == null ? '' : ', HTTP $statusCode'})';
}

/// Thin client for `https://opendata.cwa.gov.tw/api/v1/rest/datastore/{id}`.
class CwaApiClient {
  CwaApiClient({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _client = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  static const String host = 'opendata.cwa.gov.tw';
  static const String datastorePath = '/api/v1/rest/datastore/';

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  /// Builds the official request URI. [query] holds the dataset-specific
  /// parameters with their exact, case-sensitive names.
  static Uri buildUri(
    String datasetId, {
    required String authorization,
    Map<String, String> query = const {},
  }) {
    return Uri(
      scheme: 'https',
      host: host,
      path: '$datastorePath$datasetId',
      queryParameters: {
        'Authorization': authorization,
        'format': 'JSON',
        ...query,
      },
    );
  }

  /// Fetches [datasetId] and returns its validated `records` object.
  ///
  /// Throws [CwaApiException] for every failure.
  Future<Map<String, dynamic>> fetchRecords(
    String datasetId, {
    required String authorization,
    Map<String, String> query = const {},
  }) async {
    if (authorization.isEmpty) {
      throw ArgumentError('authorization must not be empty');
    }
    final uri = buildUri(datasetId, authorization: authorization, query: query);
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const CwaApiException(CwaErrorKind.network);
    } on http.ClientException {
      throw const CwaApiException(CwaErrorKind.network);
    } catch (_) {
      // Platform socket/TLS errors; the original text may contain the URI.
      throw const CwaApiException(CwaErrorKind.network);
    }

    final status = response.statusCode;
    // Authorization failures come first: the body is plain text, not JSON.
    if (status == 401 || status == 403) {
      throw CwaApiException(CwaErrorKind.authRejected, statusCode: status);
    }
    if (status == 429) {
      throw CwaApiException(CwaErrorKind.rateLimited, statusCode: status);
    }
    if (status < 200 || status >= 300) {
      throw CwaApiException(CwaErrorKind.server, statusCode: status);
    }
    return _decodeRecords(datasetId, response.bodyBytes);
  }

  static Map<String, dynamic> _decodeRecords(
    String datasetId,
    List<int> bodyBytes,
  ) {
    const invalid = CwaApiException(CwaErrorKind.invalidData);
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bodyBytes));
    } on FormatException {
      throw invalid;
    }
    if (decoded is! Map<String, dynamic>) throw invalid;
    final success = decoded['success'];
    if (success != true && success != 'true') throw invalid;
    final result = decoded['result'];
    if (result is Map && result.containsKey('resource_id')) {
      if (result['resource_id'] != datasetId) throw invalid;
    }
    final records = decoded['records'];
    if (records is! Map<String, dynamic>) throw invalid;
    return records;
  }

  /// Closes the underlying client when this instance created it.
  void close() {
    if (_ownsClient) _client.close();
  }
}
