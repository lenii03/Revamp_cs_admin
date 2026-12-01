// Release tool for appcast.xml (pure Dart, no Flutter).
//
//   dart run tool/appcast.dart keys --platform windows
//   dart run tool/appcast.dart add --platform windows --file <zip>
//       --base-url http://127.0.0.1:5500/cs-admin [--version 1.2.3+4]
//       [--notes <file.md | folder with en.md>]
//       [--critical | --critical-below 1.2.0] [--force | --force-below 1.2.0]
//       [--installer-args "..."] [--key <priv.pem>] [--dist <dir>]
//       [--appcast <file>] [--keep 10] [--openssl <path>]
//   dart run tool/appcast.dart list [--appcast <file> | --url <appcast url>]
import 'dart:io';

import 'src/appcast_tool.dart';
import 'src/tool_io.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.isEmpty || arguments.first == '--help') {
    stdout.writeln(_usage);
    return;
  }
  final command = arguments.first;
  try {
    final args = ToolArgs.parse(
      arguments.skip(1).toList(),
      flagNames: {'force', 'critical'},
    );
    final tool = AppcastTool(findRepoRoot());
    switch (command) {
      case 'keys':
        tool.keys(args);
      case 'add':
        tool.add(args);
      case 'list':
        await tool.list(args);
      default:
        stderr.writeln('Unknown command: $command\n\n$_usage');
        exitCode = 64;
    }
  } on ToolException catch (e) {
    stderr.writeln('ERROR: ${e.message}');
    exitCode = 1;
  } on FormatException catch (e) {
    stderr.writeln('ERROR: ${e.message}');
    exitCode = 1;
  }
}

const _usage = '''
Usage:
  dart run tool/appcast.dart keys --platform windows [--force]
  dart run tool/appcast.dart add --platform windows --file <package>
      --base-url <http://host:port/app-slug> [--version x.y.z+n]
      [--notes <file|folder>] [--critical | --critical-below v]
      [--force | --force-below v] [--installer-args "..."] [--key <pem>]
      [--dist <dir>] [--appcast <file>] [--keep 10] [--openssl <path>]
  dart run tool/appcast.dart list [--appcast <file> | --url <appcast url>]
''';
