// Uji kewarasan tampilan DriverCard & DriverListTile (tanpa golden file):
// tema terang & gelap, lebar grid 2/3/4 kolom, P1 (emas) & P5 (netral),
// nomor balap ada & null. Yang dicek: tidak ada exception/overflow, teks
// nama & poin tampil, warna lencana P1 = emas, dan tag Hero benar.

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/driver_standing.dart';
import 'package:gridlap_2002/providers/favorite_provider.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/driver_card.dart';
import 'package:gridlap_2002/widgets/driver_list_tile.dart';
import 'package:gridlap_2002/widgets/position_badge.dart';
import 'package:gridlap_2002/widgets/responsive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/favorite_provider_test.dart' show FakeDatabaseService;

// P1 dengan nomor balap, P5 tanpa nomor (permanentNumber null).
const p1 = DriverStanding(
  position: 1,
  points: 427,
  wins: 10,
  driverId: 'antonelli',
  permanentNumber: 12,
  code: 'ANT',
  givenName: 'Andrea Kimi',
  familyName: 'Antonelli',
  nationality: 'Italian',
  dateOfBirth: '2006-08-25',
  constructorName: 'Mercedes',
  constructorId: 'mercedes',
  imageUrl: null,
);

const p5 = DriverStanding(
  position: 5,
  points: 150.5,
  wins: 0,
  driverId: 'old_driver',
  permanentNumber: null,
  code: '',
  givenName: 'Lama',
  familyName: 'Pembalap',
  nationality: 'British',
  dateOfBirth: null,
  constructorName: 'Tim Tak Dikenal',
  constructorId: 'unknown_team',
  imageUrl: null,
);

/// Bungkus widget dengan tema + FavoriteProvider palsu.
Widget wrap(ThemeData theme, Widget child) {
  return ChangeNotifierProvider(
    create: (_) => FavoriteProvider(FakeDatabaseService()),
    child: MaterialApp(
      theme: theme,
      home: Scaffold(body: child),
    ),
  );
}

/// Warna latar lencana posisi [position] (Container di dalam PositionBadge).
Color? badgeColor(WidgetTester tester, int position) {
  final badge = find.byWidgetPredicate(
    (w) => w is PositionBadge && w.position == position,
  );
  final box = tester.widget<Container>(
    find.descendant(of: badge, matching: find.byType(Container)).first,
  );
  return (box.decoration as BoxDecoration?)?.color;
}

Finder heroWithTag(String tag) =>
    find.byWidgetPredicate((w) => w is Hero && w.tag == tag);

void main() {
  final themes = {'terang': AppTheme.light, 'gelap': AppTheme.dark};

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    group('DriverCard tema $name', () {
      // Lebar layar → 2 / 3 / 4 kolom (sama seperti HomePage).
      for (final width in [360.0, 700.0, 1000.0]) {
        final columns = gridColumnsFor(width);
        testWidgets('lebar ${width.toInt()} ($columns kolom)', (tester) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            wrap(
              theme,
              GridView.count(
                crossAxisCount: columns,
                childAspectRatio: gridAspectRatioFor(columns),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                padding: const EdgeInsets.all(8),
                children: const [
                  DriverCard(standing: p1),
                  DriverCard(standing: p5),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Antonelli'), findsOneWidget);
          expect(find.text('Pembalap'), findsOneWidget);
          expect(find.text('427 poin'), findsOneWidget);
          expect(find.text('150.5 poin'), findsOneWidget);
          // Nomor balap hanya untuk P1 (P5 permanentNumber null).
          expect(find.text('12'), findsOneWidget);
          // Lencana: P1 emas, P5 warna netral tema.
          expect(badgeColor(tester, 1), kMedalGold);
          expect(
            badgeColor(tester, 5),
            theme.colorScheme.surfaceContainerHighest,
          );
          expect(heroWithTag('driver-antonelli'), findsOneWidget);
          expect(heroWithTag('driver-old_driver'), findsOneWidget);
          // Tombol hati tetap ada untuk tiap kartu.
          expect(find.byTooltip('Tambah ke favorit'), findsNWidgets(2));
        });
      }
    });

    testWidgets('DriverListTile tema $name (lebar 360)', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          theme,
          ListView(
            padding: const EdgeInsets.all(8),
            children: const [
              DriverListTile(standing: p1),
              DriverListTile(standing: p5),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Antonelli'), findsOneWidget);
      expect(find.textContaining('Pembalap'), findsOneWidget);
      expect(find.text('427 poin'), findsOneWidget);
      expect(find.text('150.5 poin'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(badgeColor(tester, 1), kMedalGold);
      expect(badgeColor(tester, 5), theme.colorScheme.surfaceContainerHighest);
      expect(heroWithTag('driver-antonelli'), findsOneWidget);
      // Baris setinggi minimal 48dp, area sentuh tombol hati ≥ 48x48dp
      // (IconButton termasuk padding area sentuh; ikonnya sendiri 40dp).
      final fav = tester.getSize(find.byType(IconButton).first);
      expect(fav.width, greaterThanOrEqualTo(48));
      expect(fav.height, greaterThanOrEqualTo(48));
      expect(
        tester.getSize(find.byType(DriverListTile).first).height,
        greaterThanOrEqualTo(48),
      );
    });
  }

  test('medalColor: 1 emas, 2 perak, 3 perunggu, lainnya null', () {
    expect(medalColor(1), kMedalGold);
    expect(medalColor(2), kMedalSilver);
    expect(medalColor(3), kMedalBronze);
    expect(medalColor(4), isNull);
  });
}
