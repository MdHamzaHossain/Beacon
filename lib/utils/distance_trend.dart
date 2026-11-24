import 'constants.dart';

enum Trend { steady, closer, further }

/// Remembers the last distance and says whether you're getting closer.
///
/// Small GPS jitter is ignored: the distance has to change by more than
/// [AppConstants.trendThreshold] meters before the trend flips.
class DistanceTrend {
  double? _reference;
  Trend trend = Trend.steady;

  Trend update(double distance) {
    final reference = _reference;

    if (reference == null) {
      _reference = distance;
      return trend;
    }

    final change = distance - reference;

    if (change.abs() >= AppConstants.trendThreshold) {
      trend = change < 0 ? Trend.closer : Trend.further;
      _reference = distance;
    }

    return trend;
  }
}
