/// "3h 5m", "12m".
String formatDuration(double seconds) {
  final minutes = (seconds / 60).round();
  return minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';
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
