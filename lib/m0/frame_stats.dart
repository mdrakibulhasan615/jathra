/// Percentiles and janky counts for a list of frame times (milliseconds).
class FrameStats {
  FrameStats(List<double> ms)
      : count = ms.length,
        p50 = _pct(ms, .50),
        p90 = _pct(ms, .90),
        p99 = _pct(ms, .99),
        over16 = ms.where((e) => e > 16.7).length,
        over8 = ms.where((e) => e > 8.3).length;

  final int count;
  final double p50, p90, p99;
  final int over16, over8;

  static double _pct(List<double> ms, double p) {
    if (ms.isEmpty) return 0;
    final s = [...ms]..sort();
    return s[((s.length - 1) * p).round()];
  }
}
