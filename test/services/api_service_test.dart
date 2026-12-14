import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// JSON klasemen palsu (struktur sama dengan docs/API.md, 2 pembalap).
final String standingsJson = jsonEncode({
  'MRData': {
    'StandingsTable': {
      'season': '2026',
      'StandingsLists': [
        {
          'DriverStandings': [
            {
              'position': '1',
              'points': '427',
              'wins': '10',
              'Driver': {
                'driverId': 'antonelli',
                'permanentNumber': '12',
                'code': 'ANT',
                'givenName': 'Andrea Kimi',
                'familyName': 'Antonelli',
                'dateOfBirth': '2006-08-25',
                'nationality': 'Italian',
              },
              'Constructors': [
                {'constructorId': 'mercedes', 'name': 'Mercedes'},
              ],
            },
            {
              'position': '2',
              'points': '400',
              'wins': '5',
              'Driver': {
                'driverId': 'russell',
                'permanentNumber': '63',
                'code': 'RUS',
                'givenName': 'George',
                'familyName': 'Russell',
                'dateOfBirth': '1998-02-15',
                'nationality': 'British',
              },
              'Constructors': [
                {'constructorId': 'mercedes', 'name': 'Mercedes'},
              ],
            },
          ],
        },
      ],
    },
  },
});

/// media.json palsu: hanya antonelli yang punya foto.
final String mediaJson = jsonEncode({
  'drivers': {'antonelli': 'https://example.com/antonelli.png'},
  'circuits': <String, String>{},
});

const String standingsUrl = '${ApiService.baseUrl}/driverStandings.json';

/// Membuat MockClient yang menjawab per URL. Tidak ada request ke internet.
MockClient buildClient({
  required int standingsStatus,
  required int mediaStatus,
}) {
  return MockClient((request) async {
    final url = request.url.toString();
    if (url == standingsUrl) {
      return http.Response(
        standingsStatus == 200 ? standingsJson : 'error',
        standingsStatus,
      );
    }
    if (url == ApiService.mediaUrl) {
      return http.Response(
        mediaStatus == 200 ? mediaJson : 'not found',
        mediaStatus,
      );
    }
    return http.Response('URL tidak dikenal', 404);
  });
}

void main() {
  group('ApiService.fetchDriverStandings', () {
    test('200 + media.json 200 → daftar terisi dan foto ditempelkan', () async {
      final api = ApiService(
        client: buildClient(standingsStatus: 200, mediaStatus: 200),
      );

      final result = await api.fetchDriverStandings();

      expect(result.length, 2);
      expect(result[0].driverId, 'antonelli');
      expect(result[0].position, 1);
      expect(result[0].points, 427.0);
      expect(result[0].constructorName, 'Mercedes');
      // antonelli ada di media.json → imageUrl terisi.
      expect(result[0].imageUrl, 'https://example.com/antonelli.png');
      // russell tidak ada di media.json → null (fallback inisial di UI).
      expect(result[1].imageUrl, isNull);
    });

    test('media.json 404 → klasemen tetap tampil, semua imageUrl null',
        () async {
      final api = ApiService(
        client: buildClient(standingsStatus: 200, mediaStatus: 404),
      );

      final result = await api.fetchDriverStandings();

      expect(result.length, 2);
      expect(result.every((d) => d.imageUrl == null), isTrue);
    });

    test('500 → melempar ApiException berisi kode status', () async {
      final api = ApiService(
        client: buildClient(standingsStatus: 500, mediaStatus: 200),
      );

      await expectLater(
        api.fetchDriverStandings(),
        throwsA(
          isA<ApiException>().having((e) => e.message, 'message', contains('500')),
        ),
      );
    });

    test('SocketException → ApiException "Tidak ada koneksi internet"',
        () async {
      final api = ApiService(
        client: MockClient((request) async {
          throw const SocketException('offline');
        }),
      );

      await expectLater(
        api.fetchDriverStandings(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Tidak ada koneksi internet'),
          ),
        ),
      );
    });
  });
}
