// Widget test Podium (3 besar) di tab Pembalap. Semua data palsu:
// HTTP → MockClient, SQLite → FakeDatabaseService, prefs → memori.
// Yang dicek: urutan P2–P1–P3, P1 lebih besar & lebih tinggi, warna medali,
// tidak ada pembalap dobel di grid, tap → DriverDetailPage, pencarian
// menyembunyikan podium, < 3 pembalap aman, dan tarik-untuk-refresh dari
// area podium.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/driver_standing.dart';
import 'package:gridlap_2002/pages/driver_detail_page.dart';
import 'package:gridlap_2002/pages/home_page.dart';
import 'package:gridlap_2002/providers/circuit_provider.dart';
import 'package:gridlap_2002/providers/favorite_provider.dart';
import 'package:gridlap_2002/providers/note_provider.dart';
import 'package:gridlap_2002/providers/settings_provider.dart';
import 'package:gridlap_2002/providers/standings_provider.dart';
import 'package:gridlap_2002/services/api_service.dart';
import 'package:gridlap_2002/services/prefs_service.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/driver_card.dart';
import 'package:gridlap_2002/widgets/podium.dart';
import 'package:gridlap_2002/widgets/position_badge.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/favorite_provider_test.dart' show FakeDatabaseService;
import '../services/api_service_test.dart' show standingsUrl;

/// Satu baris klasemen dalam format JSON Jolpica.
Map<String, dynamic> row(
  int position,
  int points,
  String id,
  String code,
  String given,
  String family,
  String teamId,
  String teamName,
) {
  return {
    'position': '$position',
    'points': '$points',
    'wins': '0',
    'Driver': {
      'driverId': id,
      'code': code,
      'givenName': given,
      'familyName': family,
      'nationality': 'X',
    },
    'Constructors': [
      {'constructorId': teamId, 'name': teamName},
    ],
  };
}

/// 5 pembalap dengan urutan list DIACAK (P3, P1, P5, P2, P4) untuk
/// membuktikan podium memakai nilai position, bukan urutan list.
final String fiveDriversJson = jsonEncode({
  'MRData': {
    'StandingsTable': {
      'season': '2026',
      'StandingsLists': [
        {
          'DriverStandings': [
            row(
              3,
              350,
              'hamilton',
              'HAM',
              'Lewis',
              'Hamilton',
              'ferrari',
              'Ferrari',
            ),
            row(
              1,
              427,
              'antonelli',
              'ANT',
              'Kimi',
              'Antonelli',
              'mercedes',
              'Mercedes',
            ),
            row(
              5,
              200,
              'verstappen',
              'VER',
              'Max',
              'Verstappen',
              'red_bull',
              'Red Bull',
            ),
            row(
              2,
              400,
              'russell',
              'RUS',
              'George',
              'Russell',
              'mercedes',
              'Mercedes',
            ),
            row(
              4,
              300,
              'norris',
              'NOR',
              'Lando',
              'Norris',
              'mclaren',
              'McLaren',
            ),
          ],
        },
      ],
    },
  },
});

Finder heroWithTag(String tag) =>
    find.byWidgetPredicate((w) => w is Hero && w.tag == tag);

/// Warna balok podium yang berisi angka [position].
Color? blockColor(WidgetTester tester, int position) {
  final number = find.descendant(
    of: find.byType(Podium),
    matching: find.text('$position'),
  );
  final box = tester.widget<Container>(
    find.ancestor(of: number, matching: find.byType(Container)).first,
  );
  return (box.decoration as BoxDecoration?)?.color;
}

/// Pompa HomePage dengan 5 pembalap. [calls] menghitung request klasemen.
Future<void> pumpHome(WidgetTester tester, List<int> calls) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});

  final client = MockClient((request) async {
    if (request.url.toString() == standingsUrl) {
      calls[0]++;
      return http.Response(fiveDriversJson, 200);
    }
    return http.Response('not found', 404); // media.json → tanpa foto
  });
  final api = ApiService(client: client);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => StandingsProvider(api, FakeDatabaseService()),
        ),
        ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
        ChangeNotifierProvider(create: (_) => SettingsProvider(PrefsService())),
        ChangeNotifierProvider(
          create: (_) => FavoriteProvider(FakeDatabaseService()),
        ),
        // Dipakai NoteSection di DriverDetailPage (uid null → tidak baca DB).
        ChangeNotifierProvider(
          create: (_) => NoteProvider(FakeDatabaseService()),
        ),
      ],
      child: const MaterialApp(home: HomePage()),
    ),
  );
  await tester.pumpAndSettle();
}

const p1 = DriverStanding(
  position: 1,
  points: 427,
  wins: 10,
  driverId: 'antonelli',
  permanentNumber: 12,
  code: 'ANT',
  givenName: 'Kimi',
  familyName: 'Antonelli',
  nationality: 'Italian',
  dateOfBirth: null,
  constructorName: 'Mercedes',
  constructorId: 'mercedes',
  imageUrl: null,
);

const p2 = DriverStanding(
  position: 2,
  points: 400,
  wins: 5,
  driverId: 'russell',
  permanentNumber: 63,
  code: 'RUS',
  givenName: 'George',
  familyName: 'Russell',
  nationality: 'British',
  dateOfBirth: null,
  constructorName: 'Mercedes',
  constructorId: 'mercedes',
  imageUrl: null,
);

void main() {
  group('Podium di HomePage (5 pembalap)', () {
    testWidgets('P2 kiri, P1 tengah & lebih besar/tinggi, P3 kanan; '
        'warna medali; grid tanpa P1–P3', (tester) async {
      final calls = [0];
      await pumpHome(tester, calls);

      expect(find.byType(Podium), findsOneWidget);
      expect(tester.takeException(), isNull);

      final ant = heroWithTag('driver-antonelli');
      final rus = heroWithTag('driver-russell');
      final ham = heroWithTag('driver-hamilton');

      // Foto P1 lebih besar daripada P2.
      expect(tester.getSize(ant).width, greaterThan(tester.getSize(rus).width));
      // Urutan kiri → kanan: P2, P1, P3.
      expect(tester.getCenter(rus).dx, lessThan(tester.getCenter(ant).dx));
      expect(tester.getCenter(ant).dx, lessThan(tester.getCenter(ham).dx));
      // P1 "berdiri" lebih tinggi: fotonya mulai lebih atas.
      expect(tester.getTopLeft(ant).dy, lessThan(tester.getTopLeft(rus).dy));

      // Balok podium berwarna medali.
      expect(blockColor(tester, 1), kMedalGold);
      expect(blockColor(tester, 2), kMedalSilver);
      expect(blockColor(tester, 3), kMedalBronze);

      // P1–P3 hanya di podium (tidak dobel di grid), P4–P5 di grid.
      expect(find.text('Antonelli'), findsOneWidget);
      expect(find.text('Russell'), findsOneWidget);
      expect(find.text('Hamilton'), findsOneWidget);
      expect(find.byType(DriverCard), findsNWidgets(2));
      expect(find.text('Norris'), findsOneWidget);
      expect(find.text('Verstappen'), findsOneWidget);
      // Satu Hero per pembalap → tidak ada tag dobel.
      expect(ant, findsOneWidget);
      expect(find.byType(SliverGrid), findsOneWidget);
    });

    testWidgets('tap kolom P1 → DriverDetailPage; label & ukuran sentuh', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final calls = [0];
      await pumpHome(tester, calls);

      final label = find.bySemanticsLabel(
        'Podium posisi 1, Kimi Antonelli, 427 poin',
      );
      expect(label, findsOneWidget);

      // Area sentuh kolom podium ≥ 48dp.
      final inkWell = find.descendant(
        of: find.byType(Podium),
        matching: find.byType(InkWell),
      );
      expect(inkWell, findsNWidgets(3));
      final size = tester.getSize(inkWell.first);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(find.text('Antonelli'));
      await tester.pumpAndSettle();

      expect(find.byType(DriverDetailPage), findsOneWidget);
      // AppBar detail menampilkan nama lengkap P1.
      expect(find.text('Kimi Antonelli'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('saat mencari, podium hilang & P1 ada di grid', (tester) async {
      final calls = [0];
      await pumpHome(tester, calls);

      await tester.enterText(find.byType(TextField), 'merc');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(find.byType(Podium), findsNothing);
      // Antonelli & Russell (Mercedes) tampil sebagai kartu grid.
      expect(find.byType(DriverCard), findsNWidgets(2));
      expect(find.text('Antonelli'), findsOneWidget);
      expect(find.text('Russell'), findsOneWidget);
    });

    testWidgets('tarik ke bawah dari area podium → request kedua', (
      tester,
    ) async {
      final calls = [0];
      await pumpHome(tester, calls);
      expect(calls[0], 1);

      // Drag dimulai DI ATAS podium: satu CustomScrollView → RefreshIndicator
      // tetap menerima gesture.
      // Jarak 600: layar test tinggi (1920), RefreshIndicator baru "siap"
      // setelah tarikan ± 2/3 dari 25% tinggi daftar.
      await tester.fling(find.byType(Podium), const Offset(0, 600), 1000);
      // Pola resmi RefreshIndicator: pump → tunggu animasi → selesai.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(calls[0], 2);
      expect(find.byType(Podium), findsOneWidget);
    });
  });

  group('Podium kurang dari 3 pembalap', () {
    for (final entry in {
      'terang': AppTheme.light,
      'gelap': AppTheme.dark,
    }.entries) {
      testWidgets('1 dan 2 pembalap tanpa exception (tema ${entry.key})', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        for (final top in [
          [p1],
          [p2, p1], // urutan acak tetap aman
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: entry.value,
              home: Scaffold(
                body: ListView(
                  children: [Podium(top3: top, onTap: (_) {})],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Antonelli'), findsOneWidget);
          expect(find.text('427 poin'), findsOneWidget);
          expect(blockColor(tester, 1), kMedalGold);
          // Tidak ada kolom P3.
          expect(heroWithTag('driver-antonelli'), findsOneWidget);
          expect(find.text('3'), findsNothing);
        }
        // Dengan 2 pembalap: P2 tetap di kiri P1.
        expect(
          tester.getCenter(heroWithTag('driver-russell')).dx,
          lessThan(tester.getCenter(heroWithTag('driver-antonelli')).dx),
        );
      });
    }
  });
}
