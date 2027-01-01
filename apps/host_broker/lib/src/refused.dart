enum RefusalReason {
  /// The folder or the project inside it cannot be opened as asked.
  invalidPath,
  unknownAdapter,

  /// Nobody has approved this adapter for this project.
  untrusted,

  /// It was approved, but would now run something else than what was approved.
  changedSinceTrust,
  missingTools,
  unsupportedHost,
  closed,
}

/// Nothing was started. The message is for the user and holds no absolute path.
final class Refused implements Exception {
  const Refused(this.reason, this.message, {this.missingTools = const []});

  final RefusalReason reason;
  final String message;
  final List<String> missingTools;

  @override
  String toString() => 'Refused(${reason.name}): $message';
}
