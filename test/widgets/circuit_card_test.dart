// Uji tampilan CircuitCard & NetworkImageBox (tanpa golden file):
// tema terang & gelap × imageUrl null / URL gagal. Yang dicek: tidak ada
// exception, teks nama & lokasi tampil, ikon bendera cadangan ada, tag Hero
// benar, latar peta tetap terang di tema gelap, dan tinggi sentuh ≥48dp.

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/circuit.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/circuit_card.dart';
import 'package:gridlap_2002/widgets/network_image_box.dart';
import 'package:material_ui/material_ui.dart';

const albertPark = Circuit(
  circuitId: 'albert_park',
  circuitName: 'Albert Park Grand Prix Circuit',
  locality: 'Melbourne',
  country: 'Australia',
  lat: -37.8497,
  long: 144.968,
  imageUrl: null,
);

Widget wrap(ThemeData theme, Widget child) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(body: ListView(children: [child])),
  );
}

/// Warna latar Container langsung di dalam NetworkImageBox.
Color? boxColor(WidgetTester tester, Finder box) {
  final container = tester.widget<Container>(
    find.descendant(of: box, matching: find.byType(Container)).first,
  );
  return container.color ?? (container.decoration as BoxDecoration?)?.color;
}

void main() {
  final themes = {'terang': AppTheme.light, 'gelap': AppTheme.dark};

  // Tanpa URL dan URL yang gagal (di flutter_test, request gambar
  // selalu dijawab HTTP 400 → errorBuilder).
  final cases = {
    'imageUrl null': albertPark,
    'URL gagal': albertPark.withImageUrl('https://example.com/peta.png'),
  };

  for (final MapEntry(key: themeName, value: theme) in themes.entries) {
    for (final MapEntry(key: caseName, value: circuit) in cases.entries) {
      testWidgets('CircuitCard tema $themeName, $caseName', (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        var tapped = 0;
        await tester.pumpWidget(
          wrap(theme, CircuitCard(circuit: circuit, onTap: () => tapped++)),
        );
        // Beri waktu agar request gambar palsu selesai (gagal).
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Albert Park Grand Prix Circuit'), findsOneWidget);
        expect(find.text('Melbourne, Australia'), findsOneWidget);
        // Cadangan: ikon bendera + inisial.
        expect(find.byIcon(Icons.flag), findsOneWidget);
        expect(find.text('AP'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Hero && w.tag == 'circuit-albert_park',
          ),
          findsOneWidget,
        );
        // Latar peta tetap terang, juga di tema gelap.
        expect(
          boxColor(tester, find.byType(NetworkImageBox)),
          kTrackMapBackground,
        );
        // Kartu bisa ditekan dengan tinggi sentuh ≥48dp.
        final inkSize = tester.getSize(find.byType(InkWell));
        expect(inkSize.height, greaterThanOrEqualTo(48));
        await tester.tap(find.byType(CircuitCard));
        expect(tapped, 1);
      });
    }
  }

  testWidgets('CircuitCard: label Semantics satu kalimat', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      wrap(AppTheme.light, const CircuitCard(circuit: albertPark)),
    );
    expect(
      find.bySemanticsLabel(
        'Sirkuit Albert Park Grand Prix Circuit, Melbourne, Australia',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  group('NetworkImageBox', () {
    testWidgets('background diisi → latar warna itu', (tester) async {
      await tester.pumpWidget(
        wrap(
          AppTheme.dark,
          const NetworkImageBox(
            url: 'https://example.com/a.png',
            fallbackText: 'X',
            width: 100,
            height: 80,
            background: Colors.white,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(boxColor(tester, find.byType(NetworkImageBox)), Colors.white);
      // Tanpa fallback kustom → kotak teks lama tetap dipakai.
      expect(find.text('X'), findsOneWidget);
    });

    testWidgets('background null → perilaku lama (kotak teks saja)', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          AppTheme.light,
          const NetworkImageBox(
            url: null,
            fallbackText: 'ANT',
            width: 64,
            height: 64,
          ),
        ),
      );

      // Hanya satu Container: kotak cadangan berwarna primaryContainer.
      final containers = find.descendant(
        of: find.byType(NetworkImageBox),
        matching: find.byType(Container),
      );
      expect(containers, findsOneWidget);
      expect(
        boxColor(tester, find.byType(NetworkImageBox)),
        AppTheme.light.colorScheme.primaryContainer,
      );
      expect(find.text('ANT'), findsOneWidget);
    });
  });
}
