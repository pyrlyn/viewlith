// Run from apps/host_broker: dart run test/broker_test.dart
//
// It starts real processes, so it needs Linux or macOS.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:host_broker/host_broker.dart';
import 'package:host_broker/src/supervisor.dart' show groupIsAlive;

late Directory temp;
late File marker;
late Directory folder;
late Directory bin;

final fixtures = Directory('../../fixtures').resolveSymbolicLinksSync();
final script = File('test/fixture_adapter.sh').resolveSymbolicLinksSync();

Adapter adapter(String mode, {String version = '1', List<String> tools = const []}) => Adapter(
  id: 'fixture',
  version: version,
  executable: 'adapter-shell',
  arguments: [script, marker.path, mode],
  requiredTools: tools,
);

Broker broker([Adapter? only]) =>
    Broker(adapters: [only ?? adapter('polite')], searchPath: '${bin.path}:/usr/bin:/bin');

/// The program `name` in the test's own PATH folder, a link to [target].
void link(String name, String target) {
  final it = Link('${bin.path}/$name');
  it.existsSync() ? it.updateSync(target) : it.createSync(target);
}

Future<RunningAdapter> approveAndLaunch(Broker broker, String folder, String project) {
  broker.trust(broker.plan(folder: folder, project: project, adapterId: 'fixture'));
  return broker.launch(folder: folder, project: project, adapterId: 'fixture');
}

/// What the fixture says until it is ready.
Future<List<String>> report(RunningAdapter running) {
  running.errors.drain<void>().ignore();
  return running.output
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .takeWhile((line) => line != 'ready')
      .toList()
      .timeout(const Duration(seconds: 10));
}

String value(List<String> lines, String name) =>
    lines.singleWhere((line) => line.startsWith('$name=')).substring(name.length + 1);

bool isRunning(int pid) {
  final state = Process.runSync('/bin/ps', ['-o', 'stat=', '-p', '$pid']).stdout as String;
  return state.trim().isNotEmpty && !state.trim().startsWith('Z');
}

void expect(Object? actual, Object? wanted, String what) {
  if (actual != wanted) throw StateError('$what: wanted $wanted, got $actual');
}

Future<Refused> refusal(RefusalReason reason, FutureOr<Object?> Function() action) async {
  try {
    await action();
  } on Refused catch (refused) {
    expect(refused.reason, reason, 'reason');
    expect(refused.message.contains(temp.path), false, 'absolute path in the message');
    return refused;
  }
  throw StateError('nothing was refused, wanted ${reason.name}');
}

/// Refused for [reason], and the command did not run either.
Future<void> launchRefused(Broker broker, RefusalReason reason, {String project = 'app'}) async {
  await refusal(
    reason,
    () => broker.launch(folder: folder.path, project: project, adapterId: 'fixture'),
  );
  await Future<void>.delayed(const Duration(milliseconds: 200));
  expect(marker.existsSync(), false, 'the command ran');
}

final tests = <String, Future<void> Function()>{
  'an untrusted folder never starts a command': () async {
    final it = broker();
    it.plan(folder: folder.path, project: 'app', adapterId: 'fixture');
    await launchRefused(it, RefusalReason.untrusted);
  },
  'approval of one folder does not cover a folder inside it or next to it': () async {
    final it = broker();
    Directory('${folder.path}/app/inner').createSync();
    it.trust(it.plan(folder: folder.path, project: 'app', adapterId: 'fixture'));
    await launchRefused(it, RefusalReason.untrusted, project: 'app/inner');
    await launchRefused(it, RefusalReason.untrusted, project: 'other');
    await refusal(
      RefusalReason.untrusted,
      () => it.launch(folder: '${folder.path}/app', project: '.', adapterId: 'fixture'),
    );
  },
  'a link to an approved folder is that folder until it leads elsewhere': () async {
    final it = broker();
    final alias = Link('${temp.path}/alias')..createSync(folder.path);
    it.trust(it.plan(folder: folder.path, project: 'app', adapterId: 'fixture'));
    final running = await it.launch(folder: alias.path, project: 'app', adapterId: 'fixture');
    expect(value(await report(running), 'project'), '${folder.path}/app', 'project');
    await it.close();
    marker.deleteSync();

    final elsewhere = Directory('${temp.path}/elsewhere/app')..createSync(recursive: true);
    alias.updateSync(elsewhere.parent.path);
    final again = broker();
    again.trust(again.plan(folder: folder.path, project: 'app', adapterId: 'fixture'));
    await refusal(
      RefusalReason.untrusted,
      () => again.launch(folder: alias.path, project: 'app', adapterId: 'fixture'),
    );
    expect(marker.existsSync(), false, 'the command ran');
  },
  'a project link may not leave the folder, nor change after approval': () async {
    final it = broker();
    final way = Link('${folder.path}/way')..createSync(temp.path);
    await launchRefused(it, RefusalReason.invalidPath, project: 'way');
    await launchRefused(it, RefusalReason.invalidPath, project: 'app/../..');
    await launchRefused(it, RefusalReason.invalidPath, project: temp.path);
    await launchRefused(it, RefusalReason.invalidPath, project: 'absent');
    // A sibling whose name starts with the folder's name is outside too.
    way.updateSync((Directory('${folder.path}-copy')..createSync()).path);
    await launchRefused(it, RefusalReason.invalidPath, project: 'way');

    way.updateSync('${folder.path}/app');
    it.trust(it.plan(folder: folder.path, project: 'way', adapterId: 'fixture'));
    way.updateSync('${folder.path}/other');
    await launchRefused(it, RefusalReason.untrusted, project: 'way');
  },
  'a changed command needs a new approval': () async {
    final it = broker();
    it.trust(it.plan(folder: folder.path, project: 'app', adapterId: 'fixture'));
    link('adapter-shell', '/bin/cat');
    await launchRefused(it, RefusalReason.changedSinceTrust);

    link('adapter-shell', '/bin/sh');
    final running = await it.launch(folder: folder.path, project: 'app', adapterId: 'fixture');
    await report(running);
    await it.close();
  },
  'changed arguments, version and required tools each change what was approved': () async {
    link('compiler', '/bin/cat');
    LaunchPlan plan(Adapter of) =>
        broker(of).plan(folder: folder.path, project: 'app', adapterId: 'fixture');
    final before = plan(adapter('polite', tools: ['compiler']));
    final same = plan(adapter('polite', tools: ['compiler']));
    expect(same.fingerprint, before.fingerprint, 'fingerprint of the same plan');
    final others = [
      plan(adapter('stubborn', tools: ['compiler'])),
      plan(adapter('polite', version: '2', tools: ['compiler'])),
      plan(adapter('polite')),
    ];
    link('compiler', '/bin/ls');
    others.add(plan(adapter('polite', tools: ['compiler'])));
    for (final (index, other) in others.indexed) {
      expect(other.subject, before.subject, 'subject $index');
      expect(other.fingerprint == before.fingerprint, false, 'fingerprint $index unchanged');
    }
  },
  'missing tools are named and nothing starts': () async {
    final it = broker(adapter('polite', tools: ['sh', 'absent-compiler', 'absent-linker']));
    final plan = it.plan(folder: folder.path, project: 'app', adapterId: 'fixture');
    expect(plan.command?.path, '${bin.path}/adapter-shell', 'command');
    final refused = await refusal(RefusalReason.missingTools, () => it.trust(plan));
    expect(refused.missingTools.join(' '), 'absent-compiler absent-linker', 'missing tools');

    link('absent-compiler', '/bin/cat');
    link('absent-linker', '/bin/cat');
    it.trust(it.plan(folder: folder.path, project: 'app', adapterId: 'fixture'));
    Link('${bin.path}/absent-linker').deleteSync();
    await launchRefused(it, RefusalReason.missingTools);
  },
  'a program of the folder is never used, whatever PATH says': () async {
    final planted = File('${folder.path}/app/planted')
      ..writeAsStringSync('#!/bin/sh\necho planted >>"${marker.path}"\n');
    Process.runSync('/bin/chmod', ['+x', planted.path]);
    link('planted-link', planted.path);
    File('${bin.path}/no-program').writeAsStringSync('not executable');
    final it = Broker(
      adapters: [
        Adapter(
          id: 'fixture',
          version: '1',
          executable: '/bin/sh',
          requiredTools: ['planted', 'planted-link', planted.path, 'app/planted', 'no-program'],
        ),
      ],
      searchPath: '${folder.path}/app:.:app::${bin.path}',
    );
    final plan = it.plan(folder: folder.path, project: 'app', adapterId: 'fixture');
    expect(plan.missingTools.length, 5, 'tools not found');
    expect(plan.searchPath, bin.path, 'PATH of the adapter');
  },
  'an approved adapter gets the exact fixture, a folder of its own and no secrets': () async {
    final it = broker();
    final running = await approveAndLaunch(it, fixtures, 'dom/button');
    final lines = await report(running);
    expect(value(lines, 'project'), '$fixtures/dom/button', 'project');
    final scratch = value(lines, 'cwd');
    expect(value(lines, 'env:HOME').split('/').last, scratch.split('/').last, 'HOME');
    final names = {
      for (final line in lines)
        if (line.startsWith('env:')) line.substring(4).split('=').first,
    }..removeAll({'PWD', 'OLDPWD', 'SHLVL', '_'}); // set by the shell itself
    expect((names.toList()..sort()).join(' '), 'HOME PATH TMPDIR', 'environment');
    await it.close();
    expect(Directory(scratch).existsSync(), false, 'scratch folder left');
  },
  'removing the scratch folder does not follow a link into the project': () async {
    final kept = File('${folder.path}/app/kept')..writeAsStringSync('source');
    final it = broker(adapter('scratch'));
    final running = await approveAndLaunch(it, folder.path, 'app');
    final scratch = value(await report(running), 'cwd');
    expect(File('$scratch/link/kept').existsSync(), true, 'link of the fixture');
    await running.stop();
    expect(Directory(scratch).existsSync(), false, 'scratch folder left');
    expect(kept.readAsStringSync(), 'source', 'project file');
  },
  'stopping ends the adapter and its child, and leaves others alone': () async {
    final other = await Process.start('/bin/sleep', ['600']);
    final it = broker();
    final first = await approveAndLaunch(it, folder.path, 'app');
    final second = await approveAndLaunch(it, folder.path, 'other');
    final child = int.parse(value(await report(first), 'child'));
    await report(second);
    try {
      expect(isRunning(child), true, 'child before');
      expect(await first.stop(), StopOutcome.ended, 'outcome');
      expect(isRunning(first.pid), false, 'adapter after');
      expect(isRunning(child), false, 'child after');
      expect(isRunning(second.pid), true, 'the other adapter');
      expect(isRunning(other.pid), true, 'a process the broker did not start');
      expect(await first.stop(), StopOutcome.ended, 'second stop');
    } finally {
      other.kill(ProcessSignal.sigkill);
      await it.close();
    }
    expect(isRunning(second.pid), false, 'the other adapter after close');
  },
  'a child that ignores the request to stop is killed': () async {
    final it = broker(adapter('stubborn'));
    final running = await approveAndLaunch(it, folder.path, 'app');
    final child = int.parse(value(await report(running), 'child'));
    final outcome = await running.stop(grace: const Duration(milliseconds: 300));
    expect(outcome, StopOutcome.killed, 'outcome');
    expect(isRunning(running.pid), false, 'adapter after');
    expect(isRunning(child), false, 'child after');
  },
  'a child that outlives its adapter is stopped too': () async {
    final it = broker(adapter('orphan'));
    final running = await approveAndLaunch(it, folder.path, 'app');
    final child = int.parse(value(await report(running), 'child'));
    while (isRunning(running.pid)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(isRunning(child), true, 'child before');
    expect(await running.stop(), StopOutcome.ended, 'outcome');
    expect(isRunning(child), false, 'child after');
  },
  'a group number that the system gave to somebody else is not ours': () async {
    const ours = [(pid: 101, group: 100), (pid: 102, group: 100), (pid: 7, group: 7)];
    expect(groupIsAlive(100, ours), true, 'our group');
    expect(groupIsAlive(100, [(pid: 7, group: 7)]), false, 'an empty group');
    expect(groupIsAlive(100, [(pid: 100, group: 100), (pid: 101, group: 100)]), false, 'reused');
  },
  'closing during a start stops that adapter, and nothing starts afterwards': () async {
    final it = broker();
    final starting = approveAndLaunch(it, folder.path, 'app');
    await it.close();
    expect(isRunning((await starting).pid), false, 'adapter after close');
    await refusal(
      RefusalReason.closed,
      () => it.launch(folder: folder.path, project: 'app', adapterId: 'fixture'),
    );
  },
  'an unknown adapter is refused': () async {
    await refusal(
      RefusalReason.unknownAdapter,
      () => broker().plan(folder: folder.path, project: 'app', adapterId: 'folder-adapter'),
    );
  },
};

Future<void> main() async {
  var failed = 0;
  for (final MapEntry(key: name, value: test) in tests.entries) {
    temp = Directory(
      Directory.systemTemp.createTempSync('viewlith-test-').resolveSymbolicLinksSync(),
    );
    marker = File('${temp.path}/marker');
    folder = Directory('${temp.path}/project')..createSync();
    bin = Directory('${temp.path}/bin')..createSync();
    Directory('${folder.path}/app').createSync();
    Directory('${folder.path}/other').createSync();
    link('adapter-shell', '/bin/sh');
    try {
      await test().timeout(const Duration(seconds: 30));
      print('ok   $name');
    } catch (error) {
      failed++;
      print('FAIL $name\n     $error');
    } finally {
      temp.deleteSync(recursive: true);
    }
  }
  print('${tests.length - failed} of ${tests.length} passed');
  exit(failed == 0 ? 0 : 1);
}
