import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/providers/standings_provider.dart';
import 'package:gridlap_2002/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
}
