/// "3h 5m", "12m".
String formatDuration(double seconds) {
  final minutes = (seconds / 60).round();
  return minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';
}

/// "312 MB", "1.4 GB".
String formatBytes(int bytes) {
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024, unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(unit > 1 && value < 100 ? 1 : 0)} ${units[unit]}';
}

/// "1:02:03", "4:05".
String formatClock(double seconds) {
  final s = seconds.isFinite && seconds > 0 ? seconds.floor() : 0;
  String two(int n) => '$n'.padLeft(2, '0');
  final minutes = s ~/ 60;
  return minutes < 60
      ? '$minutes:${two(s % 60)}'
      : '${minutes ~/ 60}:${two(minutes % 60)}:${two(s % 60)}';
}

/// "1.25x", "2x".
String formatSpeed(double speed) =>
    '${speed.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}x';

/// "4h 12m left", or "4h 12m left (at 1.5x)" when [speed] != 1.
String formatDurationLeft(double seconds, double speed) {
  final safeSpeed = speed <= 0 ? 1.0 : speed;
  final left = formatDuration((seconds < 0 ? 0.0 : seconds) / safeSpeed);
  return safeSpeed == 1.0
      ? '$left left'
      : '$left left (at ${formatSpeed(safeSpeed)})';
}
