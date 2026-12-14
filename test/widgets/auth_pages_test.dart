// Widget test tampilan LoginPage & RegisterPage (tanpa Firebase):
// - tema terang & gelap × layar 360x640 (HP tegak) dan 800x400 (mendatar)
// - tanpa exception/overflow; latar gradasi merah → hitam; kartu form; logo
// - layar pendek: tombol bisa digulir ke layar lalu ditekan → pesan validasi

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/pages/login_page.dart';
import 'package:gridlap_2002/pages/register_page.dart';
import 'package:gridlap_2002/services/auth_service.dart';
import 'package:gridlap_2002/theme.dart';
import 'package:gridlap_2002/widgets/auth_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../widget_test.dart' show FakeAuthService;

void setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<FakeAuthService> pumpPage(
  WidgetTester tester,
  Widget page,
  ThemeData theme,
) async {
  final fakeAuth = FakeAuthService();
  await tester.pumpWidget(
    Provider<AuthService>.value(
      value: fakeAuth,
      child: MaterialApp(theme: theme, home: page),
    ),
  );
  await tester.pumpAndSettle();
  return fakeAuth;
}

/// DecoratedBox berlatar LinearGradient dengan warna pertama merah F1.
Finder gradientBox() => find.byWidgetPredicate((w) {
  if (w is! DecoratedBox) return false;
  final decoration = w.decoration;
  return decoration is BoxDecoration &&
      decoration.gradient is LinearGradient &&
      (decoration.gradient! as LinearGradient).colors.first == AppTheme.f1Red;
});

/// Logo aset, atau ikon cadangan dari errorBuilder bila aset gagal dimuat.
bool logoShown() {
  final asset = find.byWidgetPredicate(
    (w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName == 'assets/images/logo.png',
  );
  return asset.evaluate().isNotEmpty ||
      find.byIcon(Icons.sports_motorsports).evaluate().isNotEmpty;
}

void main() {
  final themes = {'terang': AppTheme.light, 'gelap': AppTheme.dark};
  const sizes = [Size(360, 640), Size(800, 400)];

  group('LoginPage tampilan', () {
    for (final theme in themes.entries) {
      for (final size in sizes) {
        testWidgets(
          'tema ${theme.key}, ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            setScreen(tester, size);
            await pumpPage(tester, const LoginPage(), theme.value);

            expect(tester.takeException(), isNull);
            expect(gradientBox(), findsOneWidget);
            expect(find.byType(AuthCard), findsOneWidget);
            expect(logoShown(), isTrue);
            expect(find.text('GridLap 2002'), findsOneWidget);
            expect(
              find.widgetWithText(FilledButton, 'Masuk', skipOffstage: false),
              findsOneWidget,
            );
            // Tombol mata tetap punya tooltip.
            expect(find.byTooltip('Tampilkan password'), findsOneWidget);
          },
        );
      }
    }

    testWidgets('800x400: gulir ke tombol Masuk → tap → pesan validasi', (
      tester,
    ) async {
      setScreen(tester, const Size(800, 400));
      final fakeAuth = await pumpPage(
        tester,
        const LoginPage(),
        AppTheme.light,
      );

      final button = find.widgetWithText(FilledButton, 'Masuk');
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(button);
      await tester.pump();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
      expect(fakeAuth.loginEmails, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('RegisterPage tampilan', () {
    for (final theme in themes.entries) {
      for (final size in sizes) {
        testWidgets(
          'tema ${theme.key}, ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            setScreen(tester, size);
            await pumpPage(tester, const RegisterPage(), theme.value);

            expect(tester.takeException(), isNull);
            expect(gradientBox(), findsOneWidget);
            expect(find.byType(AuthCard), findsOneWidget);
            expect(logoShown(), isTrue);
            expect(find.text('Daftar akun'), findsOneWidget);
            expect(
              find.widgetWithText(FilledButton, 'Daftar', skipOffstage: false),
              findsOneWidget,
            );
          },
        );
      }
    }

    testWidgets('800x400: gulir ke tombol Daftar → tap → pesan validasi', (
      tester,
    ) async {
      setScreen(tester, const Size(800, 400));
      final fakeAuth = await pumpPage(
        tester,
        const RegisterPage(),
        AppTheme.dark,
      );

      final button = find.widgetWithText(FilledButton, 'Daftar');
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(button);
      await tester.pump();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
      expect(fakeAuth.registerEmails, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
