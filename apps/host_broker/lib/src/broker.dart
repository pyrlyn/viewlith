import 'dart:io';

import 'launch_plan.dart';
import 'refused.dart';
import 'supervisor.dart';

/// Opens folders, remembers what the user approved and starts nothing else.
///
/// Approvals live as long as the broker; they are not written to disk yet.
final class Broker {
  Broker({required Iterable<Adapter> adapters, String? searchPath})
    : _adapters = {for (final adapter in adapters) adapter.id: adapter},
      _searchPath = searchPath ?? Platform.environment['PATH'] ?? '';

  final Map<String, Adapter> _adapters;
  final String _searchPath;
  final Map<String, String> _approved = {};
  final Set<Future<RunningAdapter>> _started = {};
  bool _closed = false;

  /// What would run, for the user to look at. Runs nothing.
  LaunchPlan plan({required String folder, required String project, required String adapterId}) {
    final adapter = _adapters[adapterId];
    if (adapter == null) {
      throw const Refused(RefusalReason.unknownAdapter, 'This adapter is not installed.');
    }
    return LaunchPlan.make(
      folder: folder,
      project: project,
      adapter: adapter,
      searchPath: _searchPath,
    );
  }

  /// Records that the user approved exactly this plan.
  void trust(LaunchPlan plan) {
    _refuseMissing(plan);
    _approved[plan.subject] = plan.fingerprint;
  }

  /// Starts the adapter if what would run now is what the user approved.
  Future<RunningAdapter> launch({
    required String folder,
    required String project,
    required String adapterId,
  }) async {
    if (_closed) throw const Refused(RefusalReason.closed, 'The broker is closed.');
    final now = plan(folder: folder, project: project, adapterId: adapterId);
    final approved = _approved[now.subject];
    if (approved == null) {
      throw const Refused(RefusalReason.untrusted, 'Approve this project before it can run.');
    }
    _refuseMissing(now);
    if (approved != now.fingerprint) {
      throw const Refused(
        RefusalReason.changedSinceTrust,
        'The command is not the one you approved. Look at it again before it can run.',
      );
    }
    final starting = startAdapter(now);
    _started.add(starting);
    try {
      return await starting;
    } catch (_) {
      _started.remove(starting);
      rethrow;
    }
  }

  /// Stops everything this broker started, also what is still starting.
  Future<void> close() async {
    _closed = true;
    await Future.wait([for (final starting in _started) _stop(starting)]);
  }

  static Future<void> _stop(Future<RunningAdapter> starting) async {
    final RunningAdapter adapter;
    try {
      adapter = await starting;
    } catch (_) {
      return; // It never ran, and launch() has reported it.
    }
    await adapter.stop();
  }

  static void _refuseMissing(LaunchPlan plan) {
    if (plan.missingTools.isEmpty) return;
    throw Refused(
      RefusalReason.missingTools,
      'Not found on this computer: ${plan.missingTools.join(', ')}. Install it and try again.',
      missingTools: plan.missingTools,
    );
  }
}
