import '../../../api/api.dart';

/// Lifecycle of one data section.
enum LoadStatus { idle, loading, success, error, stale }

/// Where the shown values come from.
enum DataOrigin { demo, live }

/// Immutable state of one dataset section.
///
/// `success` with an empty or null [data] is the "empty" state; the section
/// decides emptiness after its own filters (county, period, nationwide).
class DataState<T> {
  const DataState._(
    this.status, {
    this.data,
    this.error,
    this.fetchedAt,
    this.origin = DataOrigin.live,
  });

  const DataState.idle() : this._(LoadStatus.idle);

  const DataState.loading({DataOrigin origin = DataOrigin.live})
    : this._(LoadStatus.loading, origin: origin);

  const DataState.success(
    T data, {
    DataOrigin origin = DataOrigin.live,
    DateTime? fetchedAt,
  }) : this._(
         LoadStatus.success,
         data: data,
         origin: origin,
         fetchedAt: fetchedAt,
       );

  const DataState.error(CwaErrorKind error)
    : this._(LoadStatus.error, error: error);

  /// A previous success for the same conditions after a failed update.
  const DataState.stale(
    T data, {
    required CwaErrorKind error,
    required DateTime fetchedAt,
  }) : this._(LoadStatus.stale, data: data, error: error, fetchedAt: fetchedAt);

  final LoadStatus status;
  final T? data;
  final CwaErrorKind? error;

  /// When the app received the data (live only); never the data time.
  final DateTime? fetchedAt;
  final DataOrigin origin;

  /// True when [data] may be rendered.
  bool get hasResult =>
      status == LoadStatus.success || status == LoadStatus.stale;

  bool get isLoading => status == LoadStatus.loading;

  bool get isDemo => origin == DataOrigin.demo;

  String? get errorMessage =>
      error == null ? null : CwaApiException(error!).message;

  @override
  String toString() => 'DataState(${status.name}, ${origin.name})';
}
