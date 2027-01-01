import 'dart:convert';
import 'dart:io';

import 'refused.dart';

/// A program the broker may start for a project. It comes with the broker, never from the folder.
final class Adapter {
  const Adapter({
    required this.id,
    required this.version,
    required this.executable,
    this.arguments = const [],
    this.requiredTools = const [],
  });

  final String id;
  final String version;

  /// An absolute path, or a name to look up in PATH.
  final String executable;

  /// The project folder follows them as the last argument.
  final List<String> arguments;

  /// What the adapter itself starts, such as a compiler.
  final List<String> requiredTools;
}

/// A program as it was found. [path] is what starts, because some tools look at their own name;
/// [realPath] shows when the same name leads to another program.
final class Tool {
  const Tool(this.name, this.path, this.realPath);

  final String name;
  final String path;
  final String realPath;
}

/// Everything that would start for one project. Making it reads the folder and PATH and runs nothing.
final class LaunchPlan {
  LaunchPlan._({
    required this.root,
    required this.project,
    required this.adapter,
    required this.searchPath,
    required this.tools,
    required this.missingTools,
  });

  /// Both are real paths: a link that leads elsewhere tomorrow is another folder.
  final String root;
  final String project;
  final Adapter adapter;

  /// The PATH of the adapter, without relative folders and folders of the workspace.
  final String searchPath;

  /// The adapter's own program and its [Adapter.requiredTools], as far as they were found.
  final List<Tool> tools;
  final List<String> missingTools;

  /// The adapter's own program, or null when it is missing.
  Tool? get command => tools.where((tool) => tool.name == adapter.executable).firstOrNull;
  List<String> get arguments => [...adapter.arguments, project];

  /// What an approval is for.
  String get subject => jsonEncode([root, project, adapter.id]);

  /// What exactly was approved. JSON keeps the parts apart whatever they contain.
  String get fingerprint => jsonEncode([
    root,
    project,
    adapter.id,
    adapter.version,
    arguments,
    for (final tool in tools) [tool.name, tool.path, tool.realPath],
  ]);

  static LaunchPlan make({
    required String folder,
    required String project,
    required Adapter adapter,
    required String searchPath,
  }) {
    final root = _realDirectory(folder, 'The folder');
    final realProject = _realDirectory('$root/$project', 'The project');
    if (!_isInside(realProject, root)) {
      throw const Refused(RefusalReason.invalidPath, 'The project is outside the folder.');
    }

    final folders = [
      for (final entry in searchPath.split(':'))
        if (entry.startsWith('/') && _isOutside(entry, root)) entry,
    ];
    final tools = <Tool>[];
    final missing = <String>[];
    for (final name in [adapter.executable, ...adapter.requiredTools]) {
      final tool = _find(name, folders, root);
      tool == null ? missing.add(name.split('/').last) : tools.add(tool);
    }
    return LaunchPlan._(
      root: root,
      project: realProject,
      adapter: adapter,
      searchPath: folders.join(':'),
      tools: List.unmodifiable(tools),
      missingTools: List.unmodifiable(missing),
    );
  }

  static String _realDirectory(String path, String what) {
    try {
      final real = Directory(path).resolveSymbolicLinksSync();
      if (FileSystemEntity.isDirectorySync(real)) return real;
    } on FileSystemException {
      // Reported below, without the path.
    }
    throw Refused(RefusalReason.invalidPath, '$what does not exist or cannot be opened.');
  }

  static bool _isInside(String path, String root) =>
      path == root || path.startsWith(root.endsWith('/') ? root : '$root/');

  static bool _isOutside(String folder, String root) {
    try {
      return !_isInside(Directory(folder).resolveSymbolicLinksSync(), root);
    } on FileSystemException {
      return false;
    }
  }

  /// A program inside the workspace counts as missing: the folder must not choose what runs.
  static Tool? _find(String name, List<String> folders, String root) {
    final candidates = name.startsWith('/')
        ? [name]
        : [for (final folder in folders) '$folder/$name'];
    for (final path in candidates) {
      final stat = FileStat.statSync(path);
      if (stat.type != FileSystemEntityType.file || stat.mode & 0x49 == 0) continue;
      final real = File(path).resolveSymbolicLinksSync();
      if (!_isInside(real, root)) return Tool(name, path, real);
    }
    return null;
  }
}
