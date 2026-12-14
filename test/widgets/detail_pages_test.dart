// Widget test halaman detail (tanpa jaringan & tanpa SQLite asli):
// - DriverDetailPage: SliverAppBar + Hero, 4 kartu statistik, tombol hati,
//   NoteSection setelah digulir, app bar menyusut tanpa exception;
//   tema terang & gelap × lebar 360 dan 800.
// - CircuitDetailPage: Hero di luar InteractiveViewer, petunjuk cubit,
//   koordinat 4 desimal, latar peta tetap terang di tema gelap, tombol
//   "Atur ulang zoom" mengembalikan transform ke identity.

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/circuit.dart';
import 'package:gridlap_2002/models/driver_standing.dart';
import 'package:gridlap_2002/models/note.dart';
import 'package:gridlap_2002/pages/circuit_detail_page.dart';
import 'package:gridlap_2002/pages/driver_detail_page.dart';
import 'package:gridlap_2002/providers/favorite_provider.dart';
import 'package:gridlap_2002/providers/note_provider.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/circuit_card.dart';
import 'package:gridlap_2002/widgets/favorite_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/favorite_provider_test.dart' show FakeDatabaseService;

/// Fake DB yang juga mendukung catatan (disimpan di List memori).
class FakeNoteDb extends FakeDatabaseService {
  final List<Note> notes = [];

  @override
  Future<List<Note>> getNotes(String uid, String driverId) async =>
      notes.where((n) => n.uid == uid && n.driverId == driverId).toList();

  @override
  Future<int> insertNote(Note note) async {
    notes.add(note);
    return notes.length;
  }

  @override
  Future<int> deleteNote(int id) async => 0;
}

const antonelli = DriverStanding(
  position: 1,
  points: 427,
  wins: 10,
  driverId: 'antonelli',
  permanentNumber: 12,
  code: 'ANT',
  givenName: 'Kimi',
  familyName: 'Antonelli',
  nationality: 'Italian',
  dateOfBirth: '2006-08-25',
  constructorName: 'Mercedes',
  constructorId: 'mercedes',
  imageUrl: null,
);

/// Pembalap lama tanpa nomor permanen.
const oldDriver = DriverStanding(
  position: 7,
  points: 12.5,
  wins: 0,
  driverId: 'old',
  permanentNumber: null,
  code: '',
  givenName: 'Old',
  familyName: 'Driver',
  nationality: 'British',
  dateOfBirth: null,
  constructorName: 'Ferrari',
  constructorId: 'ferrari',
  imageUrl: null,
);

const albertPark = Circuit(
  circuitId: 'albert_park',
  circuitName: 'Albert Park Grand Prix Circuit',
  locality: 'Melbourne',
  country: 'Australia',
  lat: -37.8497,
  long: 144.968,
  imageUrl: null,
);

Finder heroWithTag(String tag) =>
    find.byWidgetPredicate((w) => w is Hero && w.tag == tag);

void setScreen(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Pompa DriverDetailPage dengan FavoriteProvider & NoteProvider palsu
/// (pengguna 'u1' sudah login).
Future<void> pumpDriver(
  WidgetTester tester,
  DriverStanding standing,
  ThemeData theme,
) async {
  final favorites = FavoriteProvider(FakeNoteDb())..setUser('u1');
  final notes = NoteProvider(FakeNoteDb())..setUser('u1');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: favorites),
        ChangeNotifierProvider.value(value: notes),
      ],
      child: MaterialApp(
        theme: theme,
        home: DriverDetailPage(standing: standing),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> pumpCircuit(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const CircuitDetailPage(circuit: albertPark),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final themes = {'terang': AppTheme.light, 'gelap': AppTheme.dark};

  group('DriverDetailPage', () {
    for (final MapEntry(key: themeName, value: theme) in themes.entries) {
      for (final width in [360.0, 800.0]) {
        testWidgets('tema $themeName, lebar $width: app bar, statistik, '
            'catatan, menyusut tanpa exception', (tester) async {
          final semantics = tester.ensureSemantics();
          setScreen(tester, width);
          await pumpDriver(tester, antonelli, theme);

          expect(tester.takeException(), isNull);
          expect(find.byType(SliverAppBar), findsOneWidget);
          expect(heroWithTag('driver-antonelli'), findsOneWidget);
          expect(find.bySemanticsLabel('Foto Kimi Antonelli'), findsOneWidget);
          expect(find.byType(FavoriteButton), findsOneWidget);
          expect(find.text('Kimi Antonelli'), findsOneWidget);

          // 4 kartu statistik: label + nilai.
          for (final label in ['Posisi', 'Poin', 'Menang', 'Nomor']) {
            expect(find.text(label), findsOneWidget);
          }
          expect(find.text('P1'), findsOneWidget);
          expect(find.text('427'), findsOneWidget);
          expect(find.text('10'), findsOneWidget);
          // '12' juga muncul sebagai hiasan nomor besar di app bar.
          expect(find.text('12'), findsWidgets);
          for (final label in [
            'Posisi 1',
            'Poin 427',
            'Menang 10',
            'Nomor 12',
          ]) {
            expect(find.bySemanticsLabel(label), findsOneWidget);
          }

          // Info pembalap tetap ada.
          expect(find.text('Mercedes'), findsOneWidget);
          expect(find.text('25 Agustus 2006'), findsOneWidget);

          // Gulir sampai bagian "Catatan saya" (NoteSection) terlihat.
          await tester.scrollUntilVisible(
            find.text('Catatan saya'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('Catatan saya'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Tarik ke atas → app bar menyusut, judul tetap ada.
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -600),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Kimi Antonelli'), findsOneWidget);
          // SliverAppBar bukan RenderBox → ukur FlexibleSpaceBar di dalamnya.
          final barHeight = tester
              .getSize(find.byType(FlexibleSpaceBar))
              .height;
          expect(barHeight, lessThan(320));
          semantics.dispose();
        });
      }
    }

    testWidgets('nomor null → "-", lebar 360 tanpa overflow', (tester) async {
      final semantics = tester.ensureSemantics();
      setScreen(tester, 360);
      await pumpDriver(tester, oldDriver, AppTheme.dark);

      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Nomor -'), findsOneWidget);
      expect(find.text('-'), findsWidgets);
      expect(find.text('12.5'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('CircuitDetailPage', () {
    for (final MapEntry(key: themeName, value: theme) in themes.entries) {
      testWidgets('tema $themeName: Hero membungkus InteractiveViewer, '
          'petunjuk, koordinat', (tester) async {
        setScreen(tester, 360);
        await pumpCircuit(tester, theme);

        expect(tester.takeException(), isNull);
        final hero = heroWithTag('circuit-albert_park');
        expect(hero, findsOneWidget);
        // InteractiveViewer ada DI DALAM Hero (bukan sebaliknya).
        expect(
          find.descendant(of: hero, matching: find.byType(InteractiveViewer)),
          findsOneWidget,
        );
        expect(find.text('Cubit untuk memperbesar'), findsOneWidget);
        expect(find.text('-37.8497, 144.9680'), findsOneWidget);
        expect(find.text('Melbourne'), findsOneWidget);
        expect(find.text('Australia'), findsOneWidget);

        // Latar kartu peta & kotak peta tetap terang (juga di tema gelap).
        final card = tester.widget<Card>(
          find.byKey(const ValueKey('circuit-map-card')),
        );
        expect(card.color, kTrackMapBackground);
        final box = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CircuitMap),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(box.color, kTrackMapBackground);
      });
    }

    testWidgets('cubit memperbesar, "Atur ulang zoom" → identity', (
      tester,
    ) async {
      setScreen(tester, 360);
      await pumpCircuit(tester, AppTheme.dark);

      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      final controller = viewer.transformationController!;
      expect(controller.value.isIdentity(), isTrue);

      // Gesture cubit dua jari: kedua jari menjauh → zoom in.
      final center = tester.getCenter(find.byType(InteractiveViewer));
      final g1 = await tester.startGesture(center - const Offset(20, 0));
      final g2 = await tester.startGesture(
        center + const Offset(20, 0),
        pointer: 2,
      );
      await tester.pump();
      for (var i = 1; i <= 5; i++) {
        await g1.moveTo(center - Offset(20.0 + i * 12, 0));
        await g2.moveTo(center + Offset(20.0 + i * 12, 0));
        await tester.pump();
      }
      await g1.up();
      await g2.up();
      await tester.pumpAndSettle();
      expect(controller.value.getMaxScaleOnAxis(), greaterThan(1.0));

      await tester.tap(find.byTooltip('Atur ulang zoom'));
      await tester.pumpAndSettle();
      expect(controller.value.isIdentity(), isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
