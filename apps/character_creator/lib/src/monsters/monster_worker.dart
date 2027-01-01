import 'dart:async';
import 'dart:isolate';

/// Runs jobs one after the other in one background isolate that stays:
/// what a kind works out once (a painted figure, a decoded photo tile) is
/// still there for the next build, which an isolate of its own for every
/// job would throw away each time.
class MonsterWorker<A, R> {
  MonsterWorker(this.work);

  /// A top-level or static function (it is sent to the isolate).
  final R Function(A job) work;

  final _waiting = <int, Completer<R>>{};
  Future<SendPort>? _port;
  ReceivePort? _answers;
  var _next = 0;

  Future<R> run(A job) async {
    final id = _next++;
    final done = _waiting[id] = Completer<R>();
    try {
      (await (_port ??= _start())).send((id, job));
    } catch (_) {
      _waiting.remove(id);
      rethrow;
    }
    return done.future;
  }

  Future<SendPort> _start() async {
    final answers = _answers = ReceivePort(), ready = Completer<SendPort>();
    answers.listen((m) {
      switch (m) {
        case final SendPort p:
          ready.complete(p);
        case (final int id, final Object error, final StackTrace at):
          _waiting.remove(id)?.completeError(error, at);
        case (final int id, final Object? r):
          _waiting.remove(id)?.complete(r as R);
        default:
          // It ended (out of memory, say): a new one is started next time.
          _ended(StateError('The monster builder stopped'));
      }
    });
    try {
      await Isolate.spawn(
        _serve<A, R>,
        (answers.sendPort, work),
        onExit: answers.sendPort,
        debugName: 'monster builder',
      );
    } catch (_) {
      _answers = null;
      _port = null;
      answers.close();
      rethrow;
    }
    return ready.future;
  }

  void _ended(Object error) {
    _answers?.close();
    _answers = null;
    _port = null;
    final left = [..._waiting.values];
    _waiting.clear();
    for (final c in left) {
      c.completeError(error);
    }
  }
}

void _serve<A, R>((SendPort, R Function(A)) to) {
  final (out, work) = to;
  final jobs = ReceivePort();
  out.send(jobs.sendPort);
  jobs.listen((m) {
    final (id, job) = m as (int, A);
    try {
      out.send((id, work(job)));
    } catch (e, at) {
      out.send((id, '$e', at));
    }
  });
}
