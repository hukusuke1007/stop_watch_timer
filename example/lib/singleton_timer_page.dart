import 'package:material_ui/material_ui.dart';
// ignore: depend_on_referenced_packages
import 'package:stop_watch_timer/stop_watch_timer.dart';

/// Holds one timer shared by the whole app.
///
/// Don't call dispose because it is used until the app is closed.
class SingletonTimer {
  SingletonTimer._();

  static final StopWatchTimer instance = StopWatchTimer();
}

/// The timer keeps running after leaving this page.
class SingletonTimerPage extends StatelessWidget {
  const SingletonTimerPage({super.key});

  static Future<void> navigatorPush(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const SingletonTimerPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timer = SingletonTimer.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Singleton Timer'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            StreamBuilder<int>(
              stream: timer.rawTime,
              initialData: timer.rawTime.value,
              builder: (context, snap) => Text(
                StopWatchTimer.getDisplayTime(snap.data!),
                style: const TextStyle(
                  fontSize: 40,
                  fontFamily: 'Helvetica',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: <Widget>[
                FilledButton(
                  onPressed: timer.onStartTimer,
                  child: const Text('Start'),
                ),
                FilledButton(
                  onPressed: timer.onStopTimer,
                  child: const Text('Stop'),
                ),
                FilledButton(
                  onPressed: timer.onResetTimer,
                  child: const Text('Reset'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
