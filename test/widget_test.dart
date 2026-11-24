import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:beacon/pages/setup_page.dart';
import 'package:beacon/schemas/location_point.dart';
import 'package:beacon/theme/material_theme.dart';
import 'package:beacon/theme/themes.dart';
import 'package:beacon/utils/distance_trend.dart';
import 'package:beacon/utils/geo.dart';
import 'package:beacon/widgets/tracking_view.dart';

LocationPoint point(double lat, double lng) =>
    LocationPoint(latitude: lat, longitude: lng, accuracy: 5);

void main() {
  group('Geo', () {
    test('distance of ~111 m per 0.001° latitude', () {
      final d = Geo.distance(point(0, 0), point(0.001, 0));
      expect(d, closeTo(111.2, 0.5));
    });

    test('bearing: north, east, south, west', () {
      expect(Geo.bearing(point(0, 0), point(1, 0)), closeTo(0, 0.01));
      expect(Geo.bearing(point(0, 0), point(0, 1)), closeTo(90, 0.01));
      expect(Geo.bearing(point(0, 0), point(-1, 0)), closeTo(180, 0.01));
      expect(Geo.bearing(point(0, 0), point(0, -1)), closeTo(270, 0.01));
    });

    test('formatting', () {
      expect(Geo.formatDistance(127.4), '127 m');
      expect(Geo.formatDistance(1430), '1.4 km');
      expect(Geo.compassPoint(44), 'NE');
      expect(Geo.compassPoint(359), 'N');
    });
  });

  test('declination (WMM-2025) matches published values', () {
    // NOAA: Seattle ≈ +15° E, London ≈ +1° E, Sydney ≈ +13° E (2025-2026).
    expect(
      Geo.declination(point(47.61, -122.33)),
      inInclusiveRange(14.0, 16.5),
    );
    expect(Geo.declination(point(51.51, -0.13)), inInclusiveRange(0.0, 2.5));
    expect(
      Geo.declination(point(-33.87, 151.21)),
      inInclusiveRange(12.0, 14.0),
    );
  });

  test('DistanceTrend ignores jitter and flips on real movement', () {
    final trend = DistanceTrend();
    expect(trend.update(100), Trend.steady);
    expect(trend.update(99.5), Trend.steady); // jitter
    expect(trend.update(95), Trend.closer);
    expect(trend.update(101), Trend.further);
  });

  test('nearestAngle takes the short way round', () {
    expect(nearestAngle(350, 10), 370);
    expect(nearestAngle(10, 350), -10);
    expect(nearestAngle(720, 90), 810);
  });

  group('Themes', () {
    test('names are unique and byName round-trips', () {
      final names = Themes.all.map((t) => t.name).toSet();
      expect(names.length, Themes.all.length);

      for (final theme in Themes.all) {
        expect(Themes.byName(theme.name), same(theme));
      }
      expect(Themes.byName('does not exist'), Themes.fallback);
    });

    test('every theme builds and button text is readable', () {
      for (final theme in Themes.all) {
        final data = buildMaterialTheme(theme);
        final scheme = data.colorScheme;

        final ratio = _contrast(scheme.primary, scheme.onPrimary);
        expect(
          ratio,
          greaterThan(2.0),
          reason: '${theme.name}: onPrimary is hard to read ($ratio)',
        );
      }
    });
  });

  testWidgets('Setup page shows when Firebase is missing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildMaterialTheme(Themes.tokyoNight),
        home: const SetupPage(error: 'not configured'),
      ),
    );

    expect(find.textContaining('Firebase'), findsWidgets);
    expect(find.text('not configured'), findsOneWidget);
  });

  testWidgets('Setup page survives a tiny window', (tester) async {
    tester.view.physicalSize = const Size(240, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildMaterialTheme(Themes.nord),
        home: const SetupPage(error: 'x'),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
