import 'dart:async';
import 'dart:io';

import 'launch_plan.dart';
import 'refused.dart';

enum StopOutcome {
  /// Nothing was left to stop.
  alreadyGone,

  /// Everything ended after the request to stop.
  ended,

  /// Something ignored the request and was killed.
  killed,
}

/// An adapter and every process it started, held together by a process group of their own.
///
/// A process that leaves the group on purpose (`setsid`) is not followed.
final class RunningAdapter {
  RunningAdapter._(this._process, this._group, this._scratch);

  final Process _process;
  final int _group;
  final Directory _scratch;
  Future<StopOutcome>? _stopped;

  int get pid => _process.pid;
  IOSink get input => _process.stdin;

  /// The caller has to read both, or the adapter waits once a pipe is full.
  Stream<List<int>> get output => _process.stdout;
  Stream<List<int>> get errors => _process.stderr;

  /// Asks everything to end, kills what is left after [grace] and removes the scratch folder.
  Future<StopOutcome> stop({Duration grace = const Duration(seconds: 2)}) =>
      _stopped ??= _stop(grace);

  Future<StopOutcome> _stop(Duration grace) async {
    var outcome = StopOutcome.alreadyGone;
    if (await _isAlive()) {
      outcome = StopOutcome.ended;
      Process.killPid(-_group, ProcessSignal.sigterm);
      if (!await _isGoneWithin(grace)) {
        outcome = StopOutcome.killed;
        Process.killPid(-_group, ProcessSignal.sigkill);
        if (!await _isGoneWithin(const Duration(seconds: 5))) {
          throw StateError('A process of the adapter is still running.');
        }
      }
    }
    _process.stdin.close().ignore();
    // Links inside are removed, not followed.
    if (await _scratch.exists()) await _scratch.delete(recursive: true);
    return outcome;
  }

  Future<bool> _isGoneWithin(Duration limit) async {
    final clock = Stopwatch()..start();
    while (await _isAlive()) {
      if (clock.elapsed >= limit) return false;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return true;
  }

  Future<bool> _isAlive() async => groupIsAlive(_group, await _processes());
}

/// Starts [plan] as it is. Whether it may start is for the broker to say, so this stays private to it.
Future<RunningAdapter> startAdapter(LaunchPlan plan) async {
  if (!Platform.isLinux && !Platform.isMacOS) {
    throw const Refused(
      RefusalReason.unsupportedHost,
      'The broker cannot stop a whole process tree on this system yet, so it starts nothing.',
    );
  }
  final scratch = await Directory.systemTemp.createTemp('viewlith-');
  Process? process;
  try {
    // A detached start gives the adapter its own group. The shell holds the adapter back until
    // the group is known: a quick adapter could otherwise leave children nobody can name.
    // The command travels as arguments, so the shell never reads it as a script.
    process = await Process.start(
      '/bin/sh',
      ['-c', r'read -r _ && exec "$@"', 'viewlith', plan.command!.path, ...plan.arguments],
      mode: ProcessStartMode.detachedWithStdio,
      workingDirectory: scratch.path,
      includeParentEnvironment: false,
      environment: {'PATH': plan.searchPath, 'HOME': scratch.path, 'TMPDIR': scratch.path},
    );
    process.stdin.done.ignore();
    final all = await _processes();
    final group = all.where((other) => other.pid == process!.pid).firstOrNull?.group;
    final own = all.where((other) => other.pid == pid).firstOrNull?.group;
    if (group == null || own == null || group <= 1 || group == own) {
      throw StateError('The adapter has no process group of its own.');
    }
    process.stdin.writeln('go');
    await process.stdin.flush();
    return RunningAdapter._(process, group, scratch);
  } catch (_) {
    if (process != null) Process.killPid(process.pid, ProcessSignal.sigkill);
    await scratch.delete(recursive: true);
    rethrow;
  }
}

/// Whether the group a detached start made still has a process.
///
/// The process that gave the group its number ended during the start. If the number has a process
/// again, that group is long gone and this one belongs to somebody else.
bool groupIsAlive(int group, Iterable<({int pid, int group})> processes) {
  final members = processes.where((process) => process.group == group);
  return members.isNotEmpty && members.every((process) => process.pid != group);
}

/// Every running process with its group; one that ended and waits to be collected does not count.
Future<List<({int pid, int group})>> _processes() async {
  final result = await Process.run('/bin/ps', ['-A', '-o', 'pid=,pgid=,stat=']);
  if (result.exitCode != 0) throw StateError('The list of processes cannot be read.');
  return [
    for (final line in (result.stdout as String).split('\n'))
      if (line.trim().split(RegExp(r'\s+')) case [final id, final group, final state]
          when !state.startsWith('Z'))
        (pid: int.parse(id), group: int.parse(group)),
  ];
}
