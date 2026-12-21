// Publishes a new version to pub.dev. See doc/releasing.md.
//
//   dart tool/release.dart [patch|minor|major|X.Y.Z] [--dry-run]

import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _package = 'native_ui_kit';
const _branch = 'main';
const _usage =
    'Usage: dart tool/release.dart [patch|minor|major|X.Y.Z] [--dry-run]';

/// Files that carry the version, and the text that comes right before it.
const _versionFiles = <String, String>{
  'pubspec.yaml': r'^version: ',
  'ios/$_package.podspec': r"^\s*s\.version\s*=\s*'",
  'android/build.gradle.kts': r'^version = "',
  'README.md': '^  $_package: \\^',
};
const _changelog = 'CHANGELOG.md';
const _lockFile = 'example/pubspec.lock';

var _interrupted = false;

class ReleaseError implements Exception {
  ReleaseError(this.message);
  final String message;
}

class Version implements Comparable<Version> {
  Version(this.major, this.minor, this.patch, [this.pre]);

  factory Version.parse(String text) {
    final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$')
        .firstMatch(text);
    if (m == null) throw ReleaseError('"$text" is not a version.\n$_usage');
    return Version(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), m[4]);
  }

  final int major;
  final int minor;
  final int patch;
  final String? pre;

  Version bump(String part) => switch (part) {
    'major' => Version(major + 1, 0, 0),
    'minor' => Version(major, minor + 1, 0),
    // A pre-release becomes its own final version.
    _ => Version(major, minor, pre == null ? patch + 1 : patch),
  };

  @override
  int compareTo(Version other) {
    for (final diff in <int>[
      major - other.major,
      minor - other.minor,
      patch - other.patch,
    ]) {
      if (diff != 0) return diff.sign;
    }
    if (pre == other.pre) return 0;
    // 1.0.0-dev comes before 1.0.0.
    if (pre == null) return 1;
    if (other.pre == null) return -1;
    final a = pre!.split('.');
    final b = other.pre!.split('.');
    for (var i = 0; i < a.length && i < b.length; i++) {
      final x = int.tryParse(a[i]);
      final y = int.tryParse(b[i]);
      final diff = x != null && y != null
          ? x.compareTo(y)
          : a[i].compareTo(b[i]);
      if (diff != 0) return diff.sign;
    }
    return a.length.compareTo(b.length);
  }

  @override
  String toString() => '$major.$minor.$patch${pre == null ? '' : '-$pre'}';
}

Future<void> main(List<String> args) async {
  // Child processes get Ctrl-C too. Stay alive to undo the release commit.
  final signals = ProcessSignal.sigint.watch().listen(
    (_) => _interrupted = true,
  );
  try {
    await _release(args);
  } on ReleaseError catch (e) {
    stderr.writeln('\nRelease stopped: ${e.message}');
    exitCode = 1;
  } finally {
    await signals.cancel();
  }
}

Future<void> _release(List<String> args) async {
  final dryRun = args.contains('--dry-run');
  final rest = args.where((a) => a != '--dry-run').toList();
  if (rest.length > 1) throw ReleaseError(_usage);
  final request = rest.firstOrNull;
  Directory.current = File.fromUri(Platform.script).parent.parent;

  _checkRepository();
  final published = await _publishedVersions();
  final current = Version.parse(_readVersion('pubspec.yaml'));
  final latest = published.isEmpty
      ? null
      : published.reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
  bool isPublished(Version v) => published.any((p) => p.compareTo(v) == 0);

  // An earlier run published but could not tag or push.
  if (!dryRun &&
      request == null &&
      isPublished(current) &&
      _git(['log', '-1', '--format=%s']) == 'Release $current' &&
      !_remoteHasTag('v$current')) {
    stdout.writeln('$current is on pub.dev but not tagged. Finishing it.');
    _tagAndPush(current);
    return;
  }

  final base = latest != null && latest.compareTo(current) > 0
      ? latest
      : current;
  final Version target;
  if (request == null) {
    // Release the version in pubspec.yaml if it is new, otherwise the next patch.
    target = !isPublished(current) && base.compareTo(current) == 0
        ? current
        : base.bump('patch');
  } else if (const {'patch', 'minor', 'major'}.contains(request)) {
    target = base.bump(request);
  } else {
    target = Version.parse(request);
  }
  if (isPublished(target)) {
    throw ReleaseError('$target is already on pub.dev.');
  }
  if (latest != null && target.compareTo(latest) < 0) {
    throw ReleaseError('$target is older than the published $latest.');
  }
  if (target.compareTo(current) < 0) {
    throw ReleaseError('$target is older than pubspec.yaml ($current).');
  }
  final tag = 'v$target';
  if (_git(['tag', '--list', tag]).isNotEmpty || _remoteHasTag(tag)) {
    throw ReleaseError('The tag $tag already exists.');
  }

  // Work out every edit before writing any, so a bad file changes nothing.
  final edits = <String, String>{
    _changelog: _releaseNotes(File(_changelog).readAsStringSync(), target),
    for (final path in _versionFiles.keys)
      path: _withVersion(path, target.toString()),
  };
  stdout.writeln(
    'Releasing $_package $target (published: ${latest ?? 'none'})'
    '${dryRun ? ', dry run' : ''}.',
  );

  final start = _git(['rev-parse', 'HEAD']);
  final touched = <String>[...edits.keys, _lockFile];
  void undo() {
    _git(['reset', '-q', start]);
    _git(['checkout', '-q', start, '--', ...touched]);
    stdout.writeln('Undid the version changes.');
  }

  try {
    for (final MapEntry(:key, :value) in edits.entries) {
      File(key).writeAsStringSync(value);
    }
    await _run('flutter', ['pub', 'get'], directory: 'example');
    await _run('bash', ['tool/verify_all.sh']);
    _git(['add', '--', ...touched]);
    if (_git(['diff', '--cached', '--name-only']).isNotEmpty) {
      _git(['commit', '-q', '-m', 'Release $target']);
    }
    // Fails on any warning, including files the checks left modified.
    await _run('dart', ['pub', 'publish', '--dry-run']);
  } catch (_) {
    undo();
    rethrow;
  }
  if (dryRun) {
    undo();
    stdout.writeln('Dry run passed. Nothing was published.');
    return;
  }

  // pub shows the file list and asks for confirmation itself. Use `dart pub`:
  // `flutter pub publish` pipes pub's input, so the answer never arrives.
  final publish = await Process.start('dart', [
    'pub',
    'publish',
  ], mode: ProcessStartMode.inheritStdio);
  final code = await publish.exitCode;

  // The exit code alone does not say whether the upload happened: ask pub.dev.
  final bool? live = await _waitFor(target, attempts: code == 0 ? 12 : 2);
  if (live == true) {
    _tagAndPush(target);
  } else if (code != 0 && live == false) {
    undo();
    throw ReleaseError('$target was not published.');
  } else {
    throw ReleaseError(
      'Could not confirm $target on pub.dev, so the release commit is kept '
      'and nothing was pushed. If it appears there, run this script again '
      'without arguments to tag and push it. If not, run: git reset --keep '
      '$start',
    );
  }
}

void _checkRepository() {
  final branch = _git(['rev-parse', '--abbrev-ref', 'HEAD']);
  if (branch != _branch) {
    throw ReleaseError('Switch to $_branch first; this is $branch.');
  }
  if (_git(['status', '--porcelain']).isNotEmpty) {
    throw ReleaseError('Commit or stash your changes first.');
  }
  _git(['fetch', '-q', '--tags', 'origin', _branch]);
  if (_git(['rev-list', '--count', 'HEAD..origin/$_branch']) != '0') {
    throw ReleaseError('origin/$_branch has new commits. Pull first.');
  }
}

bool _remoteHasTag(String tag) =>
    _git(['ls-remote', '--tags', 'origin', 'refs/tags/$tag']).isNotEmpty;

void _tagAndPush(Version version) {
  final tag = 'v$version';
  if (_git(['tag', '--list', tag]).isEmpty) {
    _git(['tag', '-a', tag, '-m', 'Release $version']);
  }
  try {
    _git(['push', '-q', '--atomic', 'origin', _branch, tag]);
  } on ReleaseError catch (e) {
    throw ReleaseError(
      '$version is published, but the push failed. Run: '
      'git push --atomic origin $_branch $tag\n${e.message}',
    );
  }
  stdout.writeln('Published $version and pushed $tag.');
}

String _git(List<String> args) {
  final result = Process.runSync('git', args);
  if (result.exitCode != 0) {
    throw ReleaseError('git ${args.first} failed: ${result.stderr}');
  }
  return (result.stdout as String).trim();
}

Future<void> _run(
  String command,
  List<String> args, {
  String? directory,
}) async {
  final process = await Process.start(
    command,
    args,
    workingDirectory: directory,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  if (_interrupted) throw ReleaseError('Interrupted.');
  if (code != 0) {
    throw ReleaseError('"$command ${args.join(' ')}" failed.');
  }
}

/// Every version on pub.dev, retracted ones included: none can be reused.
Future<List<Version>> _publishedVersions() async {
  final host = Platform.environment['PUB_HOSTED_URL'] ?? 'https://pub.dev';
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.getUrl(
      Uri.parse('$host/api/packages/$_package'),
    );
    final response = await request.close().timeout(const Duration(seconds: 30));
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode == 404) return <Version>[];
    if (response.statusCode != 200) {
      throw ReleaseError('$host answered ${response.statusCode}.');
    }
    final json = jsonDecode(body) as Map<String, dynamic>;
    return <Version>[
      for (final v in json['versions'] as List<dynamic>)
        Version.parse(
          ((v as Map<String, dynamic>)['version'] as String).split('+').first,
        ),
    ];
  } on IOException catch (e) {
    throw ReleaseError('Cannot reach $host: $e');
  } on TimeoutException {
    throw ReleaseError('$host did not answer in time.');
  } finally {
    client.close(force: true);
  }
}

/// Whether [version] is listed, or null when pub.dev cannot be asked.
Future<bool?> _waitFor(Version version, {required int attempts}) async {
  bool? listed;
  for (var i = 0; i < attempts; i++) {
    if (i > 0) await Future<void>.delayed(const Duration(seconds: 5));
    try {
      listed = (await _publishedVersions()).any(
        (v) => v.compareTo(version) == 0,
      );
    } on ReleaseError {
      listed = null;
    }
    if (listed == true) break;
  }
  return listed;
}

RegExp _versionPattern(String path) =>
    RegExp('(${_versionFiles[path]})([0-9A-Za-z.+-]+)', multiLine: true);

String _readVersion(String path) {
  final matches = _versionPattern(path)
      .allMatches(File(path).readAsStringSync())
      .toList();
  if (matches.length != 1) {
    throw ReleaseError('Expected one version in $path.');
  }
  return matches.single[2]!;
}

String _withVersion(String path, String version) {
  _readVersion(path);
  return File(path)
      .readAsStringSync()
      .replaceFirstMapped(_versionPattern(path), (m) => '${m[1]}$version');
}

/// Renames "## Unreleased" to the new version.
String _releaseNotes(String changelog, Version version) {
  bool hasEntries(String title) {
    final section = RegExp(
      '^## ${RegExp.escape(title)}[ \\t]*\$([\\s\\S]*?)(?=^## |(?![\\s\\S]))',
      multiLine: true,
    ).firstMatch(changelog);
    return section != null && section[1]!.trim().isNotEmpty;
  }

  final heading = RegExp(r'^## Unreleased[ \t]*$', multiLine: true);
  final unreleased = hasEntries('Unreleased');
  // The notes may already be under the version, from an earlier attempt.
  if (hasEntries('$version')) {
    if (unreleased) {
      throw ReleaseError(
        'CHANGELOG.md has both "## $version" and unreleased notes. Merge them.',
      );
    }
    return changelog;
  }
  if (!unreleased) {
    throw ReleaseError('Add notes under "## Unreleased" in CHANGELOG.md.');
  }
  return changelog.replaceFirst(heading, '## $version');
}
