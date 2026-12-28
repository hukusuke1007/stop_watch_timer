import 'dart:async';

import 'package:stop_watch_timer/stop_watch_timer.dart';
import 'package:test/test.dart';

Future<void> wait(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

void main() {
  group('getDisplayTime', () {
    const time = 5400000 + 5000 + 80; // 1h 30m 5s 80ms

    test('Should display the suffix even if the next unit is not displayed',
        () {
      expect(
        StopWatchTimer.getDisplayTime(
          time,
          minute: false,
          second: false,
          milliSecond: false,
          hoursSuffix: ' hours',
        ),
        '01 hours',
      );
    });

    test('Should display the suffix before the break', () {
      expect(
        StopWatchTimer.getDisplayTime(
          time,
          hoursRightBreak: ' ',
          minuteRightBreak: ' ',
          secondRightBreak: ' ',
          hoursSuffix: 'h',
          minuteSuffix: 'm',
          secondSuffix: 's',
          milliSecondSuffix: 'ms',
        ),
        '01h 30m 05s 08ms',
      );
    });

    test('Should not display the suffix of the unit not displayed', () {
      expect(
        StopWatchTimer.getDisplayTime(
          time,
          hours: false,
          milliSecond: false,
          hoursSuffix: 'h',
          milliSecondSuffix: 'ms',
        ),
        '90:05',
      );
    });

    test('Should display without the leading zero', () {
      expect(
        StopWatchTimer.getDisplayTime(
          time,
          hoursPadding: false,
          minutePadding: false,
          secondPadding: false,
        ),
        '1:30:5.08',
      );
    });
  });

  group('Performance', () {
    test('Should refresh every 10 ms by default', () async {
      var timesChanged = 0;
      final timer = StopWatchTimer(onChange: (_) => timesChanged++)
        ..onStartTimer();
      await wait(500);
      expect(timesChanged, inInclusiveRange(20, 51));
      await timer.dispose();
    });

    test('Should not emit the same time twice in a row', () async {
      final values = <int>[];
      final timer = StopWatchTimer(refreshTime: 1, onChange: values.add)
        ..onStartTimer();
      await wait(500);
      await timer.dispose();
      expect(values, isNotEmpty);
      expect(values.toSet().length, values.length);
    });

    test('Should not notify the preset second and minute again on start',
        () async {
      final seconds = <int>[];
      final minutes = <int>[];
      final timer = StopWatchTimer(
        presetMillisecond: 65000,
        onChangeRawSecond: seconds.add,
        onChangeRawMinute: minutes.add,
      )..onStartTimer();
      await wait(100);
      expect(seconds, isEmpty);
      expect(minutes, isEmpty);
      await timer.dispose();
    });

    test('Should not keep a timer running when started after dispose',
        () async {
      var periodicTimers = 0;
      await runZoned(
        () async {
          final timer = StopWatchTimer();
          await timer.dispose();
          timer.onStartTimer();
          expect(timer.isRunning, isFalse);
        },
        zoneSpecification: ZoneSpecification(
          createPeriodicTimer: (self, parent, zone, period, callback) {
            periodicTimers++;
            return parent.createPeriodicTimer(zone, period, callback);
          },
        ),
      );
      expect(periodicTimers, 0);
    });
  });

  group('Accuracy with a long refreshTime', () {
    test('Should add a lap with the time when it was called', () async {
      final timer = StopWatchTimer(refreshTime: 1000)..onStartTimer();
      await wait(300);
      timer.onAddLap();
      expect(timer.records.value.single.rawValue, closeTo(300, 50));
      await timer.dispose();
    });

    test('Should emit the time when it was stopped', () async {
      final timer = StopWatchTimer(refreshTime: 1000)..onStartTimer();
      await wait(300);
      timer.onStopTimer();
      await wait(0);
      expect(timer.rawTime.value, closeTo(300, 50));
      await timer.dispose();
    });

    test('Should count down the added time after the count down ended',
        () async {
      var ended = 0;
      final timer = StopWatchTimer(
        mode: StopWatchMode.countDown,
        presetMillisecond: 100,
        refreshTime: 400,
        onEnded: () => ended++,
      )..onStartTimer();
      await wait(500);
      expect(ended, 1);
      expect(timer.rawTime.value, 0);

      timer.setPresetTime(mSec: 200);
      await wait(0);
      expect(timer.rawTime.value, 200);
      await timer.dispose();
    });
  });

  group('Notifications', () {
    test('Should emit 0 once when the count down ended', () async {
      final values = <int>[];
      final events = <String>[];
      final timer = StopWatchTimer(
        mode: StopWatchMode.countDown,
        presetMillisecond: 50,
        onChange: values.add,
        onStopped: () => events.add('stopped'),
        onEnded: () => events.add('ended'),
      )..onStartTimer();
      await wait(200);
      expect(values.last, 0);
      expect(values.where((value) => value == 0), hasLength(1));
      expect(events, ['stopped', 'ended']);
      await timer.dispose();
    });

    test('Should not call onStopped and onEnded when reset while running',
        () async {
      final events = <String>[];
      final timer = StopWatchTimer(
        onStopped: () => events.add('stopped'),
        onEnded: () => events.add('ended'),
      )..onStartTimer();
      await wait(50);
      timer.onResetTimer();
      await wait(50);
      expect(events, isEmpty);
      expect(timer.isRunning, isFalse);
      await timer.dispose();
    });

    test('Should not call onChange after dispose', () async {
      var timesChanged = 0;
      final timer = StopWatchTimer(
        refreshTime: 1000,
        onChange: (_) => timesChanged++,
      )..onStartTimer();
      await wait(50);
      timer.onStopTimer();
      await timer.dispose();
      expect(timesChanged, 0);
    });

    test('Should not change the records already emitted', () async {
      final emitted = <List<StopWatchRecord>>[];
      final timer = StopWatchTimer();
      final subscription = timer.records.listen(emitted.add);
      timer.onStartTimer();
      await wait(20);
      timer.onAddLap();
      await wait(20);
      timer.onAddLap();
      await wait(0);
      expect(emitted.map((records) => records.length), [0, 1, 2]);
      await subscription.cancel();
      await timer.dispose();
    });
  });
}
