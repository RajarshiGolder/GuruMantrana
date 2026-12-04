import 'dart:async';

/// One live database query shared by every page that needs it.
///
/// Firestore charges a read for every document a new listener downloads.
/// Without sharing, each page (and each rebuild that creates a new stream)
/// opened its own listener and re-downloaded the whole result, e.g. every
/// student of the university. Here a query is opened once per session:
/// later subscribers get the latest result at once, from memory, and only
/// changed documents are downloaded (and charged) after that.
///
/// A query stays open for [linger] after its last subscriber leaves, so going
/// back and forth between pages costs nothing. Everything is closed when the
/// session ends ([clear]), so one user's data never reaches the next.
class LiveQueryCache {
  static final LiveQueryCache _instance = LiveQueryCache._internal();
  factory LiveQueryCache() => _instance;
  LiveQueryCache._internal();

  static const linger = Duration(minutes: 10);
  final Map<String, _SharedQuery<dynamic>> _entries = {};

  /// The shared stream for [key]. [open] creates the real query stream and
  /// is called only when no open query exists for [key]. The key must
  /// describe the query completely (collection, filters, scope, user).
  Stream<T> share<T>(String key, Stream<T> Function() open) {
    final entry = _entries.putIfAbsent(key, () => _SharedQuery<T>(open, () => _entries.remove(key)));
    return (entry as _SharedQuery<T>).stream;
  }

  /// Closes every shared query (at sign-in and sign-out).
  void clear() {
    for (final e in _entries.values.toList()) {
      e.dispose();
    }
    _entries.clear();
  }

  /// Number of open shared queries (for tests and diagnostics).
  int get openCount => _entries.length;
}

class _SharedQuery<T> {
  final Stream<T> Function() _open;
  final void Function() _onExpire;
  final Set<MultiStreamController<T>> _listeners = {};
  StreamSubscription<T>? _sub;
  T? _last;
  bool _hasLast = false;
  Timer? _lingerTimer;
  bool _disposed = false;

  _SharedQuery(this._open, this._onExpire);

  Stream<T> get stream => Stream<T>.multi((controller) {
        if (_disposed) {
          controller.close();
          return;
        }
        _lingerTimer?.cancel();
        _lingerTimer = null;
        _listeners.add(controller);
        if (_hasLast) controller.add(_last as T);
        _sub ??= _open().listen(
          (value) {
            _last = value;
            _hasLast = true;
            for (final l in _listeners.toList()) {
              l.add(value);
            }
          },
          onError: (Object e, StackTrace s) {
            for (final l in _listeners.toList()) {
              l.addError(e, s);
            }
            // A failed query (e.g. permission denied) is not kept: the next
            // page that asks opens it again.
            dispose();
            _onExpire();
          },
          onDone: () {
            dispose();
            _onExpire();
          },
        );
        controller.onCancel = () {
          _listeners.remove(controller);
          if (_listeners.isEmpty && !_disposed) {
            _lingerTimer = Timer(LiveQueryCache.linger, () {
              dispose();
              _onExpire();
            });
          }
        };
      }, isBroadcast: true);

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _lingerTimer?.cancel();
    _sub?.cancel();
    _sub = null;
    for (final l in _listeners.toList()) {
      l.close();
    }
    _listeners.clear();
    _last = null;
    _hasLast = false;
  }
}
