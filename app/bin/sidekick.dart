import 'dart:async';
import 'dart:io';

import 'package:sidekick/cli/cli.dart';
import 'package:sidekick/cli/store.dart';

/// `sidekick`, for the terminal: `dart compile exe bin/sidekick.dart`.
/// No Flutter in it, so it runs on a computer with no screen too.
Future<void> main(List<String> args) async {
  final cli = Cli(
    home: cliHome(),
    out: stdout,
    err: stderr,
    input: stdin,
    interactive: stdin.hasTerminal,
    liveProgress: stderr.hasTerminal,
  );
  var asked = false;
  Future<void> interrupted(ProcessSignal _) async {
    if (asked) exit(130);
    asked = true;
    final receiving = cli.server != null;
    await cli.stop();
    if (!receiving) exit(130);
  }

  ProcessSignal.sigint.watch().listen(interrupted);
  if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(interrupted);
  final code = await cli.run(args);
  await stdout.flush();
  await stderr.flush();
  exit(code);
}
