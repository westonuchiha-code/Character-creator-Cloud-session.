import 'dart:async';
import 'dart:isolate';

/// Runs jobs one after the other in one background isolate that stays:
/// what a kind works out once (a painted figure, a decoded photo tile) is
/// still there for the next build, which an isolate of its own for every
/// job would throw away each time.
///
/// A job that throws hands its error back and the next one goes on. If
/// the isolate itself dies (out of memory, say) another is started and
/// what was waiting is run on it; the job it died on is tried once more,
/// then fails.
class MonsterWorker<A, R> {
  MonsterWorker(this.work);

  /// A top-level or static function (it is sent to the isolate).
  final R Function(A job) work;

  /// What is not answered yet, the oldest (the one being run) first.
  final _waiting = <int, _Job<A, R>>{};
  _Running? _now;
  var _next = 0;

  /// Whether the isolate is there.
  bool get running => _now != null;

  /// False: it ends as soon as nothing waits for it, and is started again
  /// for each job after that (the page it is for has been closed).
  bool get stay => _stay;
  bool _stay = true;
  set stay(bool on) {
    _stay = on;
    _endIfIdle();
  }

  Future<R> run(A job) {
    final id = _next++;
    final j = _waiting[id] = _Job<A, R>(job);
    final now = _now;
    if (now == null) {
      _start();
    } else {
      _send(now, id, j);
    }
    return j.done.future;
  }

  // (Still starting: it is sent what waits once it is up.)
  void _send(_Running to, int id, _Job<A, R> j) {
    final port = to.jobs;
    if (port == null) return;
    try {
      port.send((id, j.job));
    } catch (e, at) {
      _waiting.remove(id);
      j.done.completeError(e, at);
      _endIfIdle();
    }
  }

  Future<void> _start() async {
    final answers = ReceivePort();
    final me = _now = _Running(answers);
    answers.listen((m) {
      if (!identical(me, _now)) return;
      switch (m) {
        case final SendPort p:
          me.jobs = p;
          for (final e in [..._waiting.entries]) {
            _send(me, e.key, e.value);
          }
        case (final int id, final Object error, final StackTrace at):
          _waiting.remove(id)?.done.completeError(error, at);
          _endIfIdle();
        case (final int id, final Object? r):
          _waiting.remove(id)?.done.complete(r as R);
          _endIfIdle();
        default:
          _died(StateError('The monster builder stopped'));
      }
    });
    try {
      me.isolate = await Isolate.spawn(
        _serve<A, R>,
        (answers.sendPort, work),
        onExit: answers.sendPort,
        debugName: 'monster builder',
      );
      // (Closed while it was starting.)
      if (!identical(me, _now)) me.end();
    } catch (e, at) {
      if (!identical(me, _now)) return;
      _now = null;
      me.end();
      final left = [..._waiting.values];
      _waiting.clear();
      for (final j in left) {
        j.done.completeError(e, at);
      }
    }
  }

  void _died(Object error) {
    _now?.end();
    _now = null;
    if (_waiting.isEmpty) return;
    final first = _waiting.keys.first, j = _waiting[first]!;
    if (++j.deaths > 1) {
      _waiting.remove(first);
      j.done.completeError(error, StackTrace.current);
    }
    if (_waiting.isNotEmpty) _start();
  }

  void _endIfIdle() {
    if (_stay || _waiting.isNotEmpty) return;
    _now?.end();
    _now = null;
  }
}

class _Job<A, R> {
  _Job(this.job);
  final A job;
  final done = Completer<R>();
  int deaths = 0;
}

class _Running {
  _Running(this.answers);
  final ReceivePort answers;
  SendPort? jobs;
  Isolate? isolate;

  void end() {
    answers.close();
    isolate?.kill(priority: Isolate.immediate);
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
