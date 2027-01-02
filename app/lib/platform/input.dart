import 'android.dart';
import 'input_windows.dart' if (dart.library.js_interop) 'input_windows_web.dart';
import 'linux.dart';
import 'macos.dart';
import '../core/host.dart';
import '../core/input.dart';

export '../core/input.dart';
export 'input_windows.dart' if (dart.library.js_interop) 'input_windows_web.dart';

/// What injects mouse and keyboard events on this system.
InputInjector inputForCurrentPlatform() {
  // The website's preview, in a browser: nothing to inject into.
  if (const bool.fromEnvironment('dart.library.js_interop')) return UnsupportedInputInjector();
  if (Host.isWindows) return WindowsInputInjector();
  if (Host.isAndroid) return AndroidInputInjector();
  if (Host.isMacOS) return MacInputInjector();
  if (Host.isLinux) return LinuxInputInjector();
  return UnsupportedInputInjector();
}
