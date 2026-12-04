import 'rename_crash_point.dart';

typedef RenameCrashHook = Future<void> Function(RenameCrashPoint point);

class RenameCrashInjector {
  final RenameCrashHook? hook;

  const RenameCrashInjector({this.hook});

  Future<void> hit(RenameCrashPoint point) async {
    await hook?.call(point);
  }
}
