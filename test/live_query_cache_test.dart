import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/data/live_query_cache.dart';

void main() {
  setUp(() => LiveQueryCache().clear());

  test('one query is opened for many subscribers; late subscribers get the latest value at once', () async {
    var opened = 0;
    final source = StreamController<int>.broadcast();
    Stream<int> open() {
      opened++;
      return source.stream;
    }

    final a = <int>[];
    final subA = LiveQueryCache().share('q', open).listen(a.add);
    source.add(1);
    await Future<void>.delayed(Duration.zero);

    final b = <int>[];
    final subB = LiveQueryCache().share('q', open).listen(b.add);
    await Future<void>.delayed(Duration.zero);
    source.add(2);
    await Future<void>.delayed(Duration.zero);

    expect(opened, 1);
    expect(a, [1, 2]);
    expect(b, [1, 2]); // replayed 1, then live 2
    await subA.cancel();
    await subB.cancel();
  });

  test('a query stays open after the last subscriber leaves, so coming back costs nothing', () async {
    var opened = 0;
    final source = StreamController<int>.broadcast();
    final sub = LiveQueryCache().share('q', () {
      opened++;
      return source.stream;
    }).listen((_) {});
    source.add(7);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    final again = <int>[];
    final sub2 = LiveQueryCache().share('q', () {
      opened++;
      return source.stream;
    }).listen(again.add);
    await Future<void>.delayed(Duration.zero);
    expect(opened, 1);
    expect(again, [7]);
    await sub2.cancel();
  });

  test('clear() closes everything (sign-in / sign-out) and errors are not kept', () async {
    final source = StreamController<int>.broadcast();
    var opened = 0;
    Stream<int> open() {
      opened++;
      return source.stream;
    }

    final done = Completer<void>();
    LiveQueryCache().share('q', open).listen((_) {}, onDone: done.complete);
    await Future<void>.delayed(Duration.zero);
    expect(LiveQueryCache().openCount, 1);
    LiveQueryCache().clear();
    await done.future;
    expect(LiveQueryCache().openCount, 0);

    // An error drops the entry, so the next subscriber opens the query again.
    final failing = StreamController<int>.broadcast();
    LiveQueryCache().share('e', () => failing.stream).listen((_) {}, onError: (_) {});
    await Future<void>.delayed(Duration.zero);
    failing.addError(StateError('permission-denied'));
    await Future<void>.delayed(Duration.zero);
    expect(LiveQueryCache().openCount, 0);
    LiveQueryCache().share('q', open).listen((_) {});
    await Future<void>.delayed(Duration.zero);
    expect(opened, 2);
    LiveQueryCache().clear();
  });
}
