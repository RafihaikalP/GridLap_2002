import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/providers/standings_provider.dart';
import 'package:gridlap_2002/services/api_service.dart';
import 'package:gridlap_2002/services/prefs_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service_test.dart' show standingsJson, standingsUrl;
import 'favorite_provider_test.dart' show FakeDatabaseService;

void main() {
  // Saklar "internet": true → klasemen 200, false → SocketException.
  late bool online;
  late FakeDatabaseService db;
  late StandingsProvider provider;

  setUp(() {
    online = true;
    db = FakeDatabaseService();
    final client = MockClient((request) async {
      if (!online) throw const SocketException('offline');
      if (request.url.toString() == standingsUrl) {
        return http.Response(standingsJson, 200);
      }
      return http.Response('not found', 404); // media.json → tanpa foto
    });
    provider = StandingsProvider(ApiService(client: client), db);
  });

  group('StandingsProvider + cache offline', () {
    test('API sukses → data tampil, JSON disimpan ke cache, tidak offline',
        () async {
      await provider.load();

      expect(provider.items.length, 2);
      expect(provider.isOffline, isFalse);
      expect(provider.errorMessage, isNull);
      expect(db.cache.containsKey(StandingsProvider.cacheKey), isTrue);
      expect(db.cache[StandingsProvider.cacheKey]!.json, contains('antonelli'));
    });

    test('API gagal + cache ada → data dari cache, isOffline, tanpa error',
        () async {
      await provider.load(); // online: cache terisi
      online = false;

      await provider.retry();

      expect(provider.items.length, 2);
      expect(provider.items.first.driverId, 'antonelli');
      expect(provider.isOffline, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.cachedAt, isNotNull);
      expect(provider.offlineReason, contains('Tidak ada koneksi internet'));
    });

    test('API gagal + cache kosong → errorMessage, daftar kosong, bukan offline',
        () async {
      online = false;

      await provider.load();

      expect(provider.items, isEmpty);
      expect(provider.isOffline, isFalse);
      expect(provider.errorMessage, contains('Tidak ada koneksi internet'));
    });

    test('offline lalu "Coba lagi" saat online → isOffline false', () async {
      await provider.load();
      online = false;
      await provider.retry();
      expect(provider.isOffline, isTrue);

      online = true;
      await provider.retry();

      expect(provider.isOffline, isFalse);
      expect(provider.cachedAt, isNull);
      expect(provider.errorMessage, isNull);
      expect(provider.items.length, 2);
    });
  });

  group('StandingsProvider + search debounce', () {
    // Sedikit lebih lama dari jeda debounce 400 ms.
    const wait = Duration(milliseconds: 450);

    List<String> ids() =>
        provider.filteredItems.map((d) => d.driverId).toList();

    test('filteredItems: nama, tim, kebangsaan, tidak peka huruf; kosong → semua',
        () async {
      await provider.load();

      expect(ids(), ['antonelli', 'russell']); // query kosong

      provider.setQuery('KIMI'); // nama, huruf besar
      await Future<void>.delayed(wait);
      expect(ids(), ['antonelli']);

      provider.setQuery('  merc '); // tim, spasi di-trim
      await Future<void>.delayed(wait);
      expect(ids(), ['antonelli', 'russell']);

      provider.setQuery('brit'); // kebangsaan
      await Future<void>.delayed(wait);
      expect(ids(), ['russell']);

      provider.setQuery('xyz'); // tidak ada yang cocok
      await Future<void>.delayed(wait);
      expect(provider.filteredItems, isEmpty);
      expect(provider.items.length, 2); // items tetap semua data
    });

    test('debounce: query baru diterapkan setelah 400 ms', () async {
      provider.setQuery('ant');
      expect(provider.query, ''); // belum berubah

      await Future<void>.delayed(wait);
      expect(provider.query, 'ant');
    });

    test('dua setQuery cepat → hanya yang terakhir, notify sekali', () async {
      var notified = 0;
      provider.addListener(() => notified++);

      provider.setQuery('a');
      provider.setQuery('an');
      await Future<void>.delayed(wait);

      expect(provider.query, 'an');
      expect(notified, 1);
    });

    test('clearQuery langsung tanpa menunggu', () async {
      provider.setQuery('ant');
      await Future<void>.delayed(wait);
      provider.setQuery('rus'); // Timer berjalan, lalu dibatalkan clearQuery

      provider.clearQuery();
      expect(provider.query, '');

      await Future<void>.delayed(wait);
      expect(provider.query, ''); // Timer 'rus' sudah dibatalkan
    });

    test('dispose membatalkan Timer → tidak ada notify/exception', () async {
      var notified = 0;
      provider.addListener(() => notified++);

      provider.setQuery('ant');
      provider.dispose();
      await Future<void>.delayed(wait);

      expect(notified, 0);
      expect(provider.query, '');
    });

    test('dengan PrefsService: restoreLastSearch & simpan setelah debounce',
        () async {
      SharedPreferences.setMockInitialValues({'last_search': 'merc'});
      final withPrefs = StandingsProvider(
        ApiService(client: MockClient((_) async => http.Response('', 404))),
        db,
        prefs: PrefsService(),
      );

      await withPrefs.restoreLastSearch();
      expect(withPrefs.query, 'merc');

      withPrefs.setQuery('rus');
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString(PrefsService.keyLastSearch), 'merc'); // belum ditulis

      await Future<void>.delayed(wait);
      expect(withPrefs.query, 'rus');
      expect(sp.getString(PrefsService.keyLastSearch), 'rus');

      withPrefs.clearQuery();
      await Future<void>.delayed(Duration.zero); // tunggu penulisan async
      expect(sp.getString(PrefsService.keyLastSearch), '');
      withPrefs.dispose();
    });
  });
}
