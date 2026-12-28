import 'dart:async';
import 'dart:math';

import 'package:rxdart/rxdart.dart';

/// A lap recorded by [StopWatchTimer.onAddLap].
class StopWatchRecord {
  StopWatchRecord({
    this.rawValue,
    this.hours,
    this.minute,
    this.second,
    this.displayTime,
  });

  /// Creates a record from [rawValue] in milliseconds.
  ///
  /// [isLapHours] is whether [displayTime] includes the hours.
  StopWatchRecord.fromRawValue(this.rawValue, {bool isLapHours = true})
      : hours =
            (rawValue != null) ? StopWatchTimer.getRawHours(rawValue) : null,
        minute =
            (rawValue != null) ? StopWatchTimer.getRawMinute(rawValue) : null,
        second =
            (rawValue != null) ? StopWatchTimer.getRawSecond(rawValue) : null,
        displayTime = (rawValue != null)
            ? StopWatchTimer.getDisplayTime(
                rawValue,
                hours: isLapHours,
              )
            : null;

  /// The time of the lap in milliseconds.
  int? rawValue;

  /// The total hours of [rawValue].
  int? hours;

  /// The total minutes of [rawValue]. It is 60 or more after one hour.
  int? minute;

  /// The total seconds of [rawValue]. It is 60 or more after one minute.
  int? second;

  /// [rawValue] formatted by [StopWatchTimer.getDisplayTime].
  String? displayTime;

  @override
  String toString() {
    return 'h: $hours, m: $minute, s: $second, ms: $rawValue ($displayTime)';
  }
}

/// StopWatch ExecuteType
enum StopWatchExecute { start, stop, reset, lap }

/// The direction in which [StopWatchTimer] counts.
enum StopWatchMode { countUp, countDown }

/// A timer that counts up or down.
///
/// Call [dispose] when the timer is no longer needed.
class StopWatchTimer {
  /// Creates a timer that starts from [presetMillisecond].
  StopWatchTimer({
    this.isLapHours = true,
    this.mode = StopWatchMode.countUp,
    int presetMillisecond = 0,
    this.refreshTime = 10,
    this.onChange,
    this.onChangeRawSecond,
    this.onChangeRawMinute,
    this.onStopped,
    this.onEnded,
  }) {
    /// Set presetTime
    _presetTime = presetMillisecond;
    _initialPresetTime = presetMillisecond;

    _second = getRawSecond(presetMillisecond);
    _minute = getRawMinute(presetMillisecond);

    _rawTimeController = BehaviorSubject<int>.seeded(presetMillisecond);
    _secondTimeController = BehaviorSubject<int>.seeded(_second);
    _minuteTimeController = BehaviorSubject<int>.seeded(_minute);

    _elapsedTime.listen((value) {
      // The value can arrive after dispose because it is delivered
      // asynchronously.
      if (_elapsedTime.isClosed) {
        return;
      }
      _rawTimeController.add(value);
      onChange?.call(value);
      final latestSecond = getRawSecond(value);
      if (_second != latestSecond) {
        _secondTimeController.add(latestSecond);
        _second = latestSecond;
        onChangeRawSecond?.call(latestSecond);
      }
      final latestMinute = getRawMinute(value);
      if (_minute != latestMinute) {
        _minuteTimeController.add(latestMinute);
        _minute = latestMinute;
        onChangeRawMinute?.call(latestMinute);
      }
    });
  }

  /// Whether [StopWatchRecord.displayTime] includes the hours.
  final bool isLapHours;

  /// Whether the timer counts up or down.
  final StopWatchMode mode;

  /// The interval in milliseconds at which the time is updated.
  ///
  /// A shorter interval uses more CPU, even if only [secondTime] or
  /// [minuteTime] is used. Set a longer interval if you don't display the
  /// milliseconds. The measured time stays accurate regardless of this value.
  final int refreshTime;

  /// Called with the current time in milliseconds every time it is updated.
  final void Function(int)? onChange;

  /// Called with the total seconds every time they change.
  final void Function(int)? onChangeRawSecond;

  /// Called with the total minutes every time they change.
  final void Function(int)? onChangeRawMinute;

  /// Called when the timer is stopped by [onStopTimer] or when the count down
  /// reaches 0. It is not called by [onResetTimer].
  final void Function()? onStopped;

  /// Called when the count down reaches 0. It is not called by [onResetTimer].
  final void Function()? onEnded;

  final _elapsedTime = PublishSubject<int>();

  late final BehaviorSubject<int> _rawTimeController;

  /// The current time in milliseconds, updated every [refreshTime].
  ValueStream<int> get rawTime => _rawTimeController;

  late final BehaviorSubject<int> _secondTimeController;

  /// The total seconds of the current time, updated when they change.
  ValueStream<int> get secondTime => _secondTimeController;

  late final BehaviorSubject<int> _minuteTimeController;

  /// The total minutes of the current time, updated when they change.
  ValueStream<int> get minuteTime => _minuteTimeController;

  final _recordsController = BehaviorSubject<List<StopWatchRecord>>.seeded([]);

  /// The laps added by [onAddLap]. It becomes empty by [onResetTimer].
  ValueStream<List<StopWatchRecord>> get records => _recordsController;

  final _onStoppedController = PublishSubject<bool>();

  /// Emits true at the same time as [onStopped].
  Stream<bool> get fetchStopped => _onStoppedController;

  final _onEndedController = PublishSubject<bool>();

  /// Emits true at the same time as [onEnded].
  Stream<bool> get fetchEnded => _onEndedController;

  /// Whether the timer is running.
  bool get isRunning => _timer != null && _timer!.isActive;

  /// The preset time in milliseconds passed to the constructor.
  int get initialPresetTime => _initialPresetTime;

  /// Private
  Timer? _timer;

  /// Stores the [DateTime] moment in which the current count session
  /// started.
  var _currentSessionStartTime = 0;

  /// Stores the sum of all previous count sessions.
  /// ## Caveats
  /// - If the counter is stopped, there is no current session in progress.
  var _previousTotalSessionTime = 0;
  late int _presetTime;
  late int _second;
  late int _minute;
  List<StopWatchRecord> _records = [];
  late final int _initialPresetTime;

  /// Formats [value] in milliseconds, such as "01:30:50.20".
  ///
  /// [hours], [minute], [second] and [milliSecond] are whether to display each
  /// unit.
  /// - The minutes are 0 to 59 if [hours] is true. Otherwise they are the total
  ///   minutes, so 90 minutes is displayed as "90".
  /// - The seconds are always 0 to 59, even if [minute] is false.
  /// - The milliseconds are displayed in units of 10 milliseconds, 00 to 99.
  ///
  /// [hoursRightBreak], [minuteRightBreak] and [secondRightBreak] are the
  /// separators between two units. They are displayed only if the next unit is
  /// displayed too.
  ///
  /// [hoursSuffix], [minuteSuffix], [secondSuffix] and [milliSecondSuffix] are
  /// always displayed right after each displayed unit.
  ///
  /// If [hoursPadding], [minutePadding] or [secondPadding] is false, the unit
  /// is displayed without the leading zero.
  ///
  /// ```dart
  /// StopWatchTimer.getDisplayTime(5430000); // 01:30:30.00
  /// StopWatchTimer.getDisplayTime(
  ///   5430000,
  ///   second: false,
  ///   milliSecond: false,
  ///   hoursRightBreak: ' ',
  ///   hoursSuffix: 'h',
  ///   minuteSuffix: 'm',
  ///   hoursPadding: false,
  /// ); // 1h 30m
  /// ```
  static String getDisplayTime(
    int value, {
    bool hours = true,
    bool minute = true,
    bool second = true,
    bool milliSecond = true,
    String hoursRightBreak = ':',
    String minuteRightBreak = ':',
    String secondRightBreak = '.',
    String hoursSuffix = '',
    String minuteSuffix = '',
    String secondSuffix = '',
    String milliSecondSuffix = '',
    bool hoursPadding = true,
    bool minutePadding = true,
    bool secondPadding = true,
  }) {
    final result = StringBuffer();
    if (hours) {
      result
        ..write(_pad(getRawHours(value), padding: hoursPadding))
        ..write(hoursSuffix);
    }
    if (minute) {
      if (hours) {
        result.write(hoursRightBreak);
      }
      result
        ..write(
          _pad(
            hours ? getMinute(value) : getRawMinute(value),
            padding: minutePadding,
          ),
        )
        ..write(minuteSuffix);
    }
    if (second) {
      if (minute) {
        result.write(minuteRightBreak);
      }
      result
        ..write(_pad(_getSecond(value), padding: secondPadding))
        ..write(secondSuffix);
    }
    if (milliSecond) {
      if (second) {
        result.write(secondRightBreak);
      }
      result
        ..write(getDisplayTimeMillisecond(value))
        ..write(milliSecondSuffix);
    }
    return result.toString();
  }

  static String _pad(int value, {bool padding = true}) =>
      padding ? value.toString().padLeft(2, '0') : value.toString();

  static int _getSecond(int mSec) => (mSec % 60000 / 1000).floor();

  /// Formats the total hours of [mSec] with at least two digits.
  static String getDisplayTimeHours(int mSec) => _pad(getRawHours(mSec));

  /// Formats the minutes of [mSec] with at least two digits.
  ///
  /// They are 0 to 59 if [hours] is true. Otherwise they are the total minutes.
  static String getDisplayTimeMinute(int mSec, {bool hours = false}) =>
      _pad(hours ? getMinute(mSec) : getRawMinute(mSec));

  /// Formats the seconds of [mSec], 00 to 59.
  static String getDisplayTimeSecond(int mSec) => _pad(_getSecond(mSec));

  /// Formats the milliseconds of [mSec] in units of 10 milliseconds, 00 to 99.
  static String getDisplayTimeMillisecond(int mSec) =>
      _pad((mSec % 1000 / 10).floor());

  /// Gets the total hours of [milliSecond].
  static int getRawHours(int milliSecond) =>
      (milliSecond / (3600 * 1000)).floor();

  /// Gets the minutes of [milliSecond] without the hours, 0 to 59.
  static int getMinute(int milliSecond) =>
      (milliSecond / (60 * 1000) % 60).floor();

  /// Gets the total minutes of [milliSecond].
  static int getRawMinute(int milliSecond) => (milliSecond / 60000).floor();

  /// Gets the total seconds of [milliSecond].
  static int getRawSecond(int milliSecond) => (milliSecond / 1000).floor();

  /// Converts [hour] to milliseconds.
  static int getMilliSecFromHour(int hour) => hour * (3600 * 1000);

  /// Converts [minute] to milliseconds.
  static int getMilliSecFromMinute(int minute) => minute * 60000;

  /// Converts [second] to milliseconds.
  static int getMilliSecFromSecond(int second) => second * 1000;

  /// Stops the timer and closes the streams.
  ///
  /// The timer can't be used after this. Throws an [Exception] if it is already
  /// disposed.
  Future<void> dispose() async {
    if (_elapsedTime.isClosed) {
      throw Exception(
        'This instance is already disposed. Please create timer object.',
      );
    }

    final timer = _timer;
    if (timer != null && timer.isActive) {
      timer.cancel();
    }

    // Make sure elapsed time is closed before rawTimeController. This avoids
    // failure when command `flutter test -x slow` is used to execute the tests.
    // Otherwise, the subscriptions must be canceled before disposing the
    // watch.
    await _elapsedTime.close();

    await Future.wait<void>([
      _rawTimeController.close(),
      _secondTimeController.close(),
      _minuteTimeController.close(),
      _recordsController.close(),
      _onStoppedController.close(),
      _onEndedController.close(),
    ]);
  }

  /// Starts or resumes the timer. Does nothing if it is running or disposed.
  void onStartTimer() => _start();

  /// Stops the timer. It can be resumed by [onStartTimer].
  void onStopTimer() => _stop();

  /// Stops the timer, returns to the preset time and clears [records].
  ///
  /// [onStopped] and [onEnded] are not called.
  void onResetTimer() => _reset();

  /// Adds the current time to [records]. Does nothing if it is not running.
  void onAddLap() => _lap();

  /// Sets the preset time in hours. See [setPresetTime].
  void setPresetHoursTime(int value, {bool add = true}) =>
      setPresetTime(mSec: value * 3600 * 1000, add: add);

  /// Sets the preset time in minutes. See [setPresetTime].
  void setPresetMinuteTime(int value, {bool add = true}) =>
      setPresetTime(mSec: value * 60 * 1000, add: add);

  /// Sets the preset time in seconds. See [setPresetTime].
  void setPresetSecondTime(int value, {bool add = true}) =>
      setPresetTime(mSec: value * 1000, add: add);

  /// Sets the preset time in milliseconds. It can be called while running.
  ///
  /// If [add] is true, [mSec] is added to the current preset time. Otherwise
  /// the preset time is replaced with [mSec]. A negative [mSec] reduces the
  /// time, but the time does not become less than 0.
  void setPresetTime({required int mSec, bool add = true}) {
    switch (mode) {
      case StopWatchMode.countUp:
        final currentTotalTime = _getCountUpTime();
        final currentTimeWithoutPreset = currentTotalTime - _presetTime;
        if (add) {
          if (mSec < 0 && currentTotalTime + mSec <= 0) {
            // total time will be 0
            _presetTime = -currentTimeWithoutPreset;
          } else {
            _presetTime += mSec;
          }
        } else {
          if (mSec < 0 && currentTimeWithoutPreset + mSec < 0) {
            _presetTime = -currentTimeWithoutPreset;
          } else {
            _presetTime = mSec;
          }
        }
        break;
      case StopWatchMode.countDown:
        final currentRemainingTime = _getCountDownTime();
        final currentElapsedTime = _presetTime - currentRemainingTime;
        if (add) {
          if (mSec < 0 && currentRemainingTime + mSec <= 0) {
            // total time will be 0
            _presetTime = currentElapsedTime;
          } else {
            _presetTime += mSec;
          }
        } else {
          if (mSec < 0 && currentElapsedTime + mSec < 0) {
            _presetTime = currentElapsedTime;
          } else {
            _presetTime = mSec;
          }
        }
        break;
    }
    _elapsedTime.add(_getCurrentTime());
  }

  /// Returns the preset time to [initialPresetTime].
  void clearPresetTime() {
    _presetTime = _initialPresetTime;
    _elapsedTime.add(_getCurrentTime());
  }

  void _handle(Timer timer) {
    if (_elapsedTime.isClosed) {
      return;
    }

    final time = _getCurrentTime();
    if (mode == StopWatchMode.countDown && time == 0) {
      _stop();
      _onEndedController.add(true);
      onEnded?.call();
      return;
    }
    _addElapsedTimeIfChanged(time);
  }

  void _addElapsedTimeIfChanged(int time) {
    if (time != _rawTimeController.value) {
      _elapsedTime.add(time);
    }
  }

  int _getCurrentTime() =>
      mode == StopWatchMode.countUp ? _getCountUpTime() : _getCountDownTime();

  int _getCountUpTime() =>
      _getCurrentSessionTime() + _previousTotalSessionTime + _presetTime;

  int _getCountDownTime() => max(
        _presetTime - (_getCurrentSessionTime() + _previousTotalSessionTime),
        0,
      );

  int _getCurrentSessionTime() => isRunning
      ? DateTime.now().millisecondsSinceEpoch - _currentSessionStartTime
      : 0;

  void _start() {
    if (isRunning || _elapsedTime.isClosed) {
      return;
    }
    _currentSessionStartTime = DateTime.now().millisecondsSinceEpoch;
    _timer = Timer.periodic(Duration(milliseconds: refreshTime), _handle);
  }

  void _stop() {
    if (!isRunning) {
      return;
    }
    _previousTotalSessionTime += _getCurrentSessionTime();
    if (mode == StopWatchMode.countDown) {
      // The timer can fire later than the end of the count down. Without this,
      // the delay is subtracted from the time added by [setPresetTime] later.
      _previousTotalSessionTime = min(_previousTotalSessionTime, _presetTime);
    }
    _timer?.cancel();
    _timer = null;
    _addElapsedTimeIfChanged(_getCurrentTime());
    _onStoppedController.add(true);
    onStopped?.call();
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;

    _currentSessionStartTime = 0;
    _previousTotalSessionTime = 0;
    _records = [];
    if (!_recordsController.isClosed) {
      _recordsController.add(_records);
    }
    if (!_elapsedTime.isClosed) {
      _elapsedTime.add(_presetTime);
    }
  }

  void _lap() {
    if (isRunning) {
      _records = [
        ..._records,
        StopWatchRecord.fromRawValue(
          _getCurrentTime(),
          isLapHours: isLapHours,
        ),
      ];
      _recordsController.add(_records);
    }
  }
}
