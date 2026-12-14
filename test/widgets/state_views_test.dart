// ErrorView & EmptyView (keadaan error & kosong, W4): judul, deskripsi,
// ikon dalam lingkaran, tombol, dan aman di layar pendek (tanpa overflow).

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/empty_view.dart';
import 'package:gridlap_2002/widgets/error_view.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpView(
  WidgetTester tester,
  Widget view, {
  Size size = const Size(360, 800),
  bool dark = false,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: Scaffold(body: view),
    ),
  );
}

/// FilledButton.icon / .tonalIcon membuat SUBCLASS FilledButton, jadi
/// filledButton (tipe persis) tidak menemukannya.
final Finder filledButton = find.byWidgetPredicate((w) => w is FilledButton);

void main() {
  group('ErrorView', () {
    testWidgets('judul bawaan, pesan provider, ikon, "Coba lagi" → onRetry', (
      tester,
    ) async {
      var retries = 0;
      await pumpView(
        tester,
        ErrorView(
          message: 'Tidak ada koneksi internet. Periksa jaringan Anda.',
          onRetry: () => retries++,
        ),
      );

      expect(find.text('Gagal memuat data'), findsOneWidget);
      expect(find.textContaining('Tidak ada koneksi internet'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);

      // Tombol menonjol: FilledButton, lebar ≥200 dan tinggi ≥48dp.
      final button = find.ancestor(
        of: find.text('Coba lagi'),
        matching: filledButton,
      );
      expect(button, findsOneWidget);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(200));
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(find.text('Coba lagi'));
      expect(retries, 1);
    });

    testWidgets('judul & ikon kustom; lingkaran ikon errorContainer', (
      tester,
    ) async {
      await pumpView(
        tester,
        ErrorView(
          title: 'Server bermasalah',
          icon: Icons.dns_outlined,
          message: 'Kode 500',
          onRetry: () {},
        ),
        dark: true,
      );

      expect(find.text('Server bermasalah'), findsOneWidget);
      expect(find.text('Gagal memuat data'), findsNothing);
      expect(find.byIcon(Icons.dns_outlined), findsOneWidget);

      final circle = tester.widget<Container>(
        find.ancestor(
          of: find.byIcon(Icons.dns_outlined),
          matching: find.byType(Container),
        ),
      );
      final deco = circle.decoration as BoxDecoration;
      expect(deco.shape, BoxShape.circle);
      expect(deco.color, AppTheme.dark.colorScheme.errorContainer);
    });

    testWidgets('360x400 (pendek) → tidak overflow, tombol tetap bisa '
        'dijangkau', (tester) async {
      var retries = 0;
      await pumpView(
        tester,
        ErrorView(
          message:
              'Server sedang bermasalah (kode 500). Silakan coba beberapa '
              'saat lagi. Pesan panjang ini sengaja dibuat beberapa baris '
              'agar tinggi isi melebihi layar yang pendek.',
          onRetry: () => retries++,
        ),
        size: const Size(360, 400),
      );

      expect(tester.takeException(), isNull);
      // Isi bisa digulir; tombol "Coba lagi" tetap bisa ditekan.
      await tester.ensureVisible(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coba lagi'));
      expect(retries, 1);
    });

    testWidgets('800x300 (HP mendatar) → tidak overflow', (tester) async {
      await pumpView(
        tester,
        ErrorView(message: 'Kode 500', onRetry: () {}),
        size: const Size(800, 300),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });

  group('EmptyView', () {
    testWidgets('judul bawaan, pesan, ikon; tanpa onRefresh → tanpa tombol', (
      tester,
    ) async {
      await pumpView(
        tester,
        const EmptyView(
          message: 'Tekan ikon hati untuk menyimpan.',
          icon: Icons.favorite_border,
        ),
      );

      expect(find.text('Belum ada data'), findsOneWidget);
      expect(find.text('Tekan ikon hati untuk menyimpan.'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(filledButton, findsNothing);
      expect(find.text('Muat ulang'), findsNothing);
    });

    testWidgets('dengan onRefresh & judul → tombol "Muat ulang"', (
      tester,
    ) async {
      var refreshes = 0;
      await pumpView(
        tester,
        EmptyView(
          title: 'Klasemen belum tersedia',
          message: 'Belum ada data klasemen.',
          onRefresh: () => refreshes++,
        ),
        dark: true,
      );

      expect(find.text('Klasemen belum tersedia'), findsOneWidget);
      expect(find.text('Muat ulang'), findsOneWidget);
      expect(tester.getSize(filledButton).height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Muat ulang'));
      expect(refreshes, 1);
    });

    testWidgets('360x400 → tidak overflow', (tester) async {
      await pumpView(
        tester,
        EmptyView(
          message:
              'Belum ada data sirkuit. Coba muat ulang beberapa saat '
              'lagi.',
          onRefresh: () {},
        ),
        size: const Size(360, 400),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Muat ulang'), findsOneWidget);
    });
  });
}
