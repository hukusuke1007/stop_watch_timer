## 3.3.0
- Changed the default `refreshTime` from 1 to 10 milliseconds to reduce CPU usage. Set `refreshTime: 1` to keep the previous interval.
- Added suffix and padding parameters to `getDisplayTime` [#47](https://github.com/hukusuke1007/stop_watch_timer/issues/47).
- `rawTime` and `onChange` no longer notify the same time repeatedly while running.
- `rawTime` and laps now have the exact time when the timer is stopped or the lap is added, regardless of `refreshTime`.
- `records` now emits a new list for each lap.
- Fixed the time added after the count down ended being reduced by the delay of the timer.
- Fixed `onChangeRawSecond` and `onChangeRawMinute` being called on start with the unchanged preset time in count up mode.
- Fixed the internal timer running forever when `onStartTimer` is called after `dispose`.
- Improved the documentation [#46](https://github.com/hukusuke1007/stop_watch_timer/issues/46), and added how to know when the timer finished [#57](https://github.com/hukusuke1007/stop_watch_timer/issues/57) and the example of a singleton [#35](https://github.com/hukusuke1007/stop_watch_timer/issues/35).

## 3.2.3
Updated dev dependencies.
Updated example code for Flutter 3.50.4 (Kotlin DSL, Swift Package Manager, UIScene lifecycle, material_ui).

# 3.2.2
Bug fix [#53](https://github.com/hukusuke1007/stop_watch_timer/pull/53).

## 3.2.1
Bug fix [#50](https://github.com/hukusuke1007/stop_watch_timer/pull/50).
Updated example code.

## 3.2.0
Updated RxDart.
Added test code and refactored code [#49](https://github.com/hukusuke1007/stop_watch_timer/pull/49).

## 3.1.1
Fix pubspec.yaml

## 3.1.0+4
Updated README.

## 3.1.0+3
Updated README.

## 3.1.0+2
Updated README.

## 3.1.0+1
Updated README.

## 3.1.0
Added refreshTime parameter. [#38](https://github.com/hukusuke1007/stop_watch_timer/pull/38)

## 3.0.2
Bug fix (see issue [#37](https://github.com/hukusuke1007/stop_watch_timer/pull/37)).

## 3.0.1
Bug fix (see issue [#36](https://github.com/hukusuke1007/stop_watch_timer/issues/36)).

## 3.0.0
Update dependency constraints to sdk: '>=2.17.0 <4.0.0'.
Removed _executeController, execute, onExecute IF.

## 2.0.0
Breaking change
 - Renamed function. onStop => onStopped, fetchStop => fetchStopped
 - Changed timer execution IF.
   - onStartTimer, onStopTimer, onResetTimer, onAddLap
Fixed
 - Bug that caused 0 to be listened to during countdown.
 - Modified example code.
 - Updated README.

## 1.5.0
Setting specific values to timer (#27)

## 1.4.0
Added onStop callback and fetchStop stream, Added fetchEnded stream.

## 1.3.1
Modified initialPresetTime.

## 1.3.0
Can be set preset time in running timer. Added clearPresetTime and onEnded.

## 1.2.0+1
Modified README.

## 1.2.0
Updated Plugin.

## 1.1.0+1
Modified README.

## 1.1.0
Added count down mode.

## 1.0.0
Updated rxdart plugin.

## 0.8.0-nullsafety.0
Changed version.

## 0.7.0-nullsafety.0
Migrate this package to null safety.

## 0.7.0
Update Plugins

## 0.6.0+1
Updated README.

## 0.6.0
Added Hours Feature.
Added Set Preset Time Functions for Hours, Minute, Second.
Bug fix. 

## 0.5.0+1
Updated plugins.

## 0.5.0
Added preset time feature.

## 0.4.0
Updated rxdart plugin.

## 0.3.0
Added callback function of onChangeSecond and onChangeMinute.

## 0.2.0+2
Deleted unnecessary files.

## 0.2.0+1
Updated document.

## 0.2.0
Refactoring stream. Added RxDart.

## 0.1.2+1
Updated document.

## 0.1.2
Refactoring execute.

## 0.1.1
Added function of getDisplayTimeMinute, getDisplayTimeSecond, getDisplayTimeMilliSecond. Added callback function.

## 0.1.0+5
Updated gif.

## 0.1.0+4
Updated document.

## 0.1.0+3
Updated document.

## 0.1.0+2
Updated description.

## 0.1.0+1
Updated gif.

## 0.1.0
First release.