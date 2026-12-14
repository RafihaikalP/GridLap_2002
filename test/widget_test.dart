// Widget test (W8). Tidak memakai MyApp/main() karena keduanya butuh
// Firebase asli. Setiap test memompa (pump) widget terkecil yang diperlukan
// dan mengganti semua layanan luar dengan versi palsu:
// - HTTP      → MockClient (package:http/testing.dart)
// - SQLite    → FakeDatabaseService (List/Map di memori)
// - Firebase  → FakeAuthService (mencatat panggilan, tidak ke server)
// - SharedPreferences → setMockInitialValues (memori)

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/cache_entry.dart';
import 'package:gridlap_2002/pages/home_page.dart';
import 'package:gridlap_2002/pages/login_page.dart';
import 'package:gridlap_2002/providers/circuit_provider.dart';
import 'package:gridlap_2002/providers/favorite_provider.dart';
import 'package:gridlap_2002/providers/settings_provider.dart';
import 'package:gridlap_2002/providers/standings_provider.dart';
import 'package:gridlap_2002/services/api_service.dart';
import 'package:gridlap_2002/services/auth_service.dart';
import 'package:gridlap_2002/services/prefs_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Pakai ulang data & fake dari unit test agar tidak ditulis dua kali.
import 'providers/favorite_provider_test.dart' show FakeDatabaseService;
import 'services/api_service_test.dart' show standingsJson, standingsUrl;

/// Pengganti AuthService: tidak menyentuh Firebase sama sekali.
/// Hanya mencatat argumen login/register agar bisa dicek oleh test.
class FakeAuthService implements AuthService {
  final List<String> loginEmails = [];
  final List<String> registerEmails = [];

  @override
  Future<void> login(String email, String password) async {
    // Simpan apa adanya (trim dilakukan AuthService asli, bukan halaman).
    loginEmails.add(email);
  }

  @override
  Future<void> register(String email, String password) async {
    registerEmails.add(email);
  }

  @override
  Future<void> logout() async {}

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  User? get currentUser => null;
}

void main() {
  group('HomePage tab Pembalap', () {
    testWidgets('error 500 → tombol "Coba lagi" → data tampil', (tester) async {
      // Layar lebih tinggi agar kartu grid muat (default 800x600).
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});

      // Panggilan pertama ke klasemen → 500, berikutnya → 200.
      var standingsCalls = 0;
      final client = MockClient((request) async {
        if (request.url.toString() == standingsUrl) {
          standingsCalls++;
          if (standingsCalls == 1) return http.Response('error', 500);
          return http.Response(standingsJson, 200);
        }
        // media.json & URL lain: 404 → foto null → kotak inisial (tanpa
        // Image.network, jadi tidak ada request gambar).
        return http.Response('not found', 404);
      });
      final api = ApiService(client: client);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => StandingsProvider(api, FakeDatabaseService()),
            ),
            ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
            ChangeNotifierProvider(
              create: (_) => SettingsProvider(PrefsService()),
            ),
            ChangeNotifierProvider(
              create: (_) => FavoriteProvider(FakeDatabaseService()),
            ),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );

      // load() dijadwalkan lewat addPostFrameCallback; MockClient langsung
      // menjawab, jadi setelah beberapa frame keadaan error sudah tampil.
      await tester.pumpAndSettle();

      expect(standingsCalls, 1);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.textContaining('500'), findsOneWidget);
      expect(find.textContaining('Server sedang bermasalah'), findsOneWidget);

      // Tekan "Coba lagi" → retry() → request kedua → 200.
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(standingsCalls, 2);
      expect(find.text('Coba lagi'), findsNothing);
      expect(find.textContaining('Antonelli'), findsOneWidget);
      expect(find.textContaining('Russell'), findsOneWidget);
      expect(find.text('427 poin'), findsOneWidget);
    });

    testWidgets('API gagal + ada cache → banner "Mode offline" → "Coba lagi"', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});

      // Cache SQLite palsu sudah berisi klasemen dari sesi online sebelumnya.
      final db = FakeDatabaseService();
      db.cache[StandingsProvider.cacheKey] = CacheEntry(
        key: StandingsProvider.cacheKey,
        json: standingsJson,
        updatedAt: DateTime(2026, 12, 1, 9, 5),
      );

      // Panggilan pertama ke klasemen → 500, berikutnya → 200.
      var standingsCalls = 0;
      final client = MockClient((request) async {
        if (request.url.toString() == standingsUrl) {
          standingsCalls++;
          if (standingsCalls == 1) return http.Response('error', 500);
          return http.Response(standingsJson, 200);
        }
        return http.Response('not found', 404);
      });
      final api = ApiService(client: client);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => StandingsProvider(api, db)),
            ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
            ChangeNotifierProvider(
              create: (_) => SettingsProvider(PrefsService()),
            ),
            ChangeNotifierProvider(
              create: (_) => FavoriteProvider(FakeDatabaseService()),
            ),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      // Bukan ErrorView: data cache tampil + banner offline.
      expect(find.text('Mode offline'), findsOneWidget);
      expect(find.textContaining('01/12/2026 09:05'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.textContaining('Antonelli'), findsOneWidget);

      // Internet kembali → "Coba lagi" → banner hilang.
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(standingsCalls, 2);
      expect(find.text('Mode offline'), findsNothing);
      expect(find.textContaining('Antonelli'), findsOneWidget);
    });

    testWidgets('cari "russ" → hanya Russell; "zzz" → tidak cocok → hapus', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});

      // Klasemen selalu 200 (Antonelli + Russell).
      final client = MockClient((request) async {
        if (request.url.toString() == standingsUrl) {
          return http.Response(standingsJson, 200);
        }
        return http.Response('not found', 404);
      });
      final api = ApiService(client: client);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => StandingsProvider(api, FakeDatabaseService()),
            ),
            ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
            ChangeNotifierProvider(
              create: (_) => SettingsProvider(PrefsService()),
            ),
            ChangeNotifierProvider(
              create: (_) => FavoriteProvider(FakeDatabaseService()),
            ),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Antonelli'), findsOneWidget);
      expect(find.textContaining('Russell'), findsOneWidget);

      // Ketik "russ" → tunggu debounce 400 ms di provider → filter aktif.
      await tester.enterText(find.byType(TextField), 'russ');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(find.textContaining('Antonelli'), findsNothing);
      expect(find.textContaining('Russell'), findsOneWidget);

      // Tidak ada yang cocok → pesan + tombol "Hapus pencarian".
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Tidak ada pembalap yang cocok'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget); // field tetap ada

      // Hapus pencarian → clearQuery() langsung (tanpa debounce).
      await tester.tap(find.text('Hapus pencarian'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Tidak ada pembalap yang cocok'),
        findsNothing,
      );
      expect(find.textContaining('Antonelli'), findsOneWidget);
      expect(find.textContaining('Russell'), findsOneWidget);
    });
  });

  // Layout responsif (bonus): jumlah kolom grid mengikuti lebar layar.
  group('HomePage grid responsif', () {
    // (lebar, tinggi, kolom yang diharapkan)
    const cases = [
      (400.0, 800.0, 2), // HP tegak
      (700.0, 400.0, 3), // HP mendatar
      (1000.0, 800.0, 4), // tablet
    ];

    for (final (width, height, columns) in cases) {
      testWidgets('${width.toInt()}x${height.toInt()} → $columns kolom', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({});

        final client = MockClient((request) async {
          if (request.url.toString() == standingsUrl) {
            return http.Response(standingsJson, 200);
          }
          return http.Response('not found', 404);
        });
        final api = ApiService(client: client);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => StandingsProvider(api, FakeDatabaseService()),
              ),
              ChangeNotifierProvider(create: (_) => CircuitProvider(api)),
              ChangeNotifierProvider(
                create: (_) => SettingsProvider(PrefsService()),
              ),
              ChangeNotifierProvider(
                create: (_) => FavoriteProvider(FakeDatabaseService()),
              ),
            ],
            child: const MaterialApp(home: HomePage()),
          ),
        );
        await tester.pumpAndSettle();

        // Grid kini SliverGrid di dalam CustomScrollView (di bawah podium).
        // skipOffstage: false → tetap ketemu walau grid di bawah layar
        // (layar 700x400: podium memenuhi area yang terlihat).
        final grid = tester.widget<SliverGrid>(
          find.byType(SliverGrid, skipOffstage: false),
        );
        final delegate = grid.gridDelegate;
        expect(delegate, isA<SliverGridDelegateWithFixedCrossAxisCount>());
        expect(
          (delegate as SliverGridDelegateWithFixedCrossAxisCount)
              .crossAxisCount,
          columns,
        );
        expect(find.textContaining('Antonelli'), findsOneWidget);
        // Tidak ada RenderFlex overflow atau exception lain.
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('LoginPage validasi', () {
    late FakeAuthService fakeAuth;

    Future<void> pumpLogin(WidgetTester tester) async {
      fakeAuth = FakeAuthService();
      await tester.pumpWidget(
        Provider<AuthService>.value(
          value: fakeAuth,
          child: const MaterialApp(home: LoginPage()),
        ),
      );
    }

    Finder emailField() => find.byType(TextFormField).at(0);
    Finder passwordField() => find.byType(TextFormField).at(1);
    Finder masukButton() => find.widgetWithText(FilledButton, 'Masuk');

    testWidgets('field kosong → pesan error, login tidak dipanggil', (
      tester,
    ) async {
      await pumpLogin(tester);

      await tester.tap(masukButton());
      await tester.pump();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
      expect(fakeAuth.loginEmails, isEmpty);
    });

    testWidgets('email salah format → pesan error; input valid → login', (
      tester,
    ) async {
      await pumpLogin(tester);

      await tester.enterText(emailField(), 'abc');
      await tester.enterText(passwordField(), '123');
      await tester.tap(masukButton());
      await tester.pump();

      expect(find.text('Format email tidak valid'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
      expect(fakeAuth.loginEmails, isEmpty);

      await tester.enterText(emailField(), '  rafi@contoh.com  ');
      await tester.enterText(passwordField(), 'rahasia123');
      await tester.tap(masukButton());
      await tester.pump();

      expect(find.text('Format email tidak valid'), findsNothing);
      expect(find.text('Password minimal 6 karakter'), findsNothing);
      // login dipanggil tepat sekali; isinya email yang diketik (setelah
      // di-trim sama dengan alamat yang benar).
      expect(fakeAuth.loginEmails.length, 1);
      expect(fakeAuth.loginEmails.single.trim(), 'rafi@contoh.com');
    });
  });
}
