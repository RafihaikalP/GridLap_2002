// Skeleton loading: animasi denyut (AnimationController eksplisit), bentuk
// kartu kerangka di tema terang/gelap, dan HomePage yang menampilkan
// skeleton (bukan spinner) saat data pertama sedang dimuat.
//
// PENTING: SkeletonPulse memakai repeat() → animasi tidak pernah selesai,
// jadi pumpAndSettle() akan time out selama skeleton terlihat. Di sini
// selalu dipakai pump() / pump(durasi) sampai skeleton hilang.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/pages/home_page.dart';
import 'package:gridlap_2002/providers/circuit_provider.dart';
import 'package:gridlap_2002/providers/favorite_provider.dart';
import 'package:gridlap_2002/providers/settings_provider.dart';
import 'package:gridlap_2002/providers/standings_provider.dart';
import 'package:gridlap_2002/services/api_service.dart';
import 'package:gridlap_2002/services/prefs_service.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/skeleton_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/favorite_provider_test.dart' show FakeDatabaseService;
import '../services/api_service_test.dart' show standingsJson, standingsUrl;

const String circuitsUrl = '${ApiService.baseUrl}/circuits.json';

const String circuitsJson = '''
{"MRData": {"CircuitTable": {"Circuits": [
  {"circuitId": "albert_park",
   "circuitName": "Albert Park Grand Prix Circuit",
   "Location": {"lat": "-37.8497", "long": "144.968",
                "locality": "Melbourne", "country": "Australia"}}
]}}}
''';

/// Nilai opacity FadeTransition milik SkeletonPulse saat ini.
double pulseOpacity(WidgetTester tester) {
  final fade = tester.widget<FadeTransition>(
    find.descendant(
      of: find.byType(SkeletonPulse),
      matching: find.byType(FadeTransition),
    ),
  );
  return fade.opacity.value;
}

void main() {
  group('SkeletonPulse', () {
    testWidgets('opacity berdenyut 0.4 → ~0.7 → 1.0 lalu kembali', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SkeletonPulse(child: SizedBox(width: 100, height: 100)),
        ),
      );

      // Frame pertama: controller di 0 → Tween begin 0.4.
      expect(pulseOpacity(tester), closeTo(0.4, 0.001));

      // Setengah durasi (450 ms): easeInOut(0.5) = 0.5 → 0.4 + 0.6×0.5 = 0.7.
      await tester.pump(const Duration(milliseconds: 450));
      final mid = pulseOpacity(tester);
      expect(mid, greaterThan(0.4));
      expect(mid, closeTo(0.7, 0.01));

      // Akhir (900 ms): opacity penuh.
      await tester.pump(const Duration(milliseconds: 450));
      expect(pulseOpacity(tester), closeTo(1.0, 0.01));

      // repeat(reverse: true): 450 ms kemudian turun lagi.
      await tester.pump(const Duration(milliseconds: 450));
      expect(pulseOpacity(tester), closeTo(0.7, 0.01));
    });

    testWidgets('dispose menghentikan ticker (tanpa exception/kebocoran)', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: SkeletonPulse(child: SizedBox())),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Ganti pohon widget → State SkeletonPulse dibuang → dispose().
      // Bila controller tidak di-dispose, flutter_test menggagalkan test
      // dengan "A Ticker was active when the State was disposed".
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
      expect(find.byType(SkeletonPulse), findsNothing);
      // pumpAndSettle selesai (tidak time out) → tidak ada animasi yang
      // masih meminta frame, jadi ticker benar-benar berhenti.
      await tester.pumpAndSettle();
    });

    testWidgets('SkeletonLoading: label pembaca layar, bentuk disembunyikan', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: SkeletonLoading(
              label: 'Memuat klasemen...',
              child: SkeletonCircuitCard(),
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Memuat klasemen...'), findsOneWidget);
      expect(find.byType(ExcludeSemantics), findsWidgets);
      handle.dispose();
      // Buang animasi berulang sebelum test selesai.
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Bentuk skeleton tanpa overflow', () {
    for (final dark in [false, true]) {
      for (final width in [360.0, 800.0]) {
        final mode = dark ? 'gelap' : 'terang';
        testWidgets('tema $mode, lebar ${width.toInt()}', (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final theme = dark ? AppTheme.dark : AppTheme.light;
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SkeletonPulse(
                  child: ListView(
                    padding: const EdgeInsets.all(8),
                    children: [
                      // Satu kartu grid dengan ukuran dari grid asli
                      // (2 kolom, rasio 0.7).
                      const SizedBox(
                        width: 170,
                        height: 170 / 0.7,
                        child: SkeletonDriverCard(),
                      ),
                      // Kartu grid terkecil (4 kolom di 840 dp, rasio 0.8).
                      const SizedBox(
                        width: 200,
                        height: 200 / 0.8,
                        child: SkeletonDriverCard(),
                      ),
                      const SkeletonListTile(),
                      const SkeletonCircuitCard(),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.byType(SkeletonDriverCard), findsNWidgets(2));
          expect(find.byType(SkeletonListTile), findsOneWidget);
          expect(find.byType(SkeletonCircuitCard), findsOneWidget);

          // Blok peta sirkuit 120x90 seperti CircuitCard asli.
          final mapBlock = find.descendant(
            of: find.byType(SkeletonCircuitCard),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.constraints?.maxWidth == 120 &&
                  w.constraints?.maxHeight == 90,
            ),
          );
          expect(mapBlock, findsOneWidget);
          // Warna kotak = surfaceContainerHighest tema yang aktif.
          final deco = tester.widget<Container>(mapBlock).decoration;
          expect(
            (deco as BoxDecoration).color,
            theme.colorScheme.surfaceContainerHighest,
          );

          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('HomePage saat loading → skeleton', () {
    late Completer<http.Response> standingsResponse;
    late Completer<http.Response> circuitsResponse;

    Future<void> pumpHome(WidgetTester tester, SettingsProvider settings) {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      standingsResponse = Completer();
      circuitsResponse = Completer();
      // Respons sengaja ditahan (Completer) → provider tetap isLoading.
      final client = MockClient((request) {
        final url = request.url.toString();
        if (url == standingsUrl) return standingsResponse.future;
        if (url == circuitsUrl) return circuitsResponse.future;
        return Future.value(http.Response('not found', 404));
      });
      final api = ApiService(client: client);

      return tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => StandingsProvider(api, FakeDatabaseService()),
            ),
            ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider(
              create: (_) => FavoriteProvider(FakeDatabaseService()),
            ),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
    }

    testWidgets('grid: SkeletonDriverCard → data; tab Sirkuit: '
        'SkeletonCircuitCard → data', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsProvider(PrefsService());
      await pumpHome(tester, settings);
      // Frame 2: load() (postFrameCallback) → isLoading → skeleton.
      await tester.pump();

      expect(find.byType(SkeletonDriverCard), findsWidgets);
      expect(find.byType(SkeletonListTile), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(TextField), findsOneWidget); // pencarian tetap ada

      // Data datang → skeleton hilang, kartu asli tampil.
      standingsResponse.complete(http.Response(standingsJson, 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonDriverCard), findsNothing);
      expect(find.textContaining('Antonelli'), findsOneWidget);

      // Pindah ke tab Sirkuit (animasi TabBarView ±300 ms).
      await tester.tap(find.text('Sirkuit'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      // Frame berikutnya: load() tab Sirkuit (postFrameCallback) sudah
      // memanggil notifyListeners → skeleton dibangun.
      await tester.pump();

      expect(find.byType(SkeletonCircuitCard), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      circuitsResponse.complete(http.Response(circuitsJson, 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonCircuitCard), findsNothing);
      expect(find.text('Albert Park Grand Prix Circuit'), findsOneWidget);
      // Skeleton sudah hilang → boleh pumpAndSettle lagi.
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('mode list → SkeletonListTile', (tester) async {
      SharedPreferences.setMockInitialValues({
        PrefsService.keyViewMode: SettingsProvider.viewList,
      });
      final settings = SettingsProvider(PrefsService());
      await settings.load();
      expect(settings.isGrid, isFalse);

      await pumpHome(tester, settings);
      await tester.pump();

      expect(find.byType(SkeletonListTile), findsWidgets);
      expect(find.byType(SkeletonDriverCard), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      standingsResponse.complete(http.Response(standingsJson, 200));
      circuitsResponse.complete(http.Response(circuitsJson, 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonListTile), findsNothing);
      expect(find.textContaining('Antonelli'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });
}
