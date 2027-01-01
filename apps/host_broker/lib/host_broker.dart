/// Decides what may start for an opened folder, starts it and stops it.
///
/// Uses `dart:io`, so it never becomes part of the Web workbench.
library;

export 'src/broker.dart';
export 'src/launch_plan.dart' show Adapter, LaunchPlan, Tool;
export 'src/refused.dart';
export 'src/supervisor.dart' show RunningAdapter, StopOutcome;
