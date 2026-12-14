import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/models/driver_standing.dart';

void main() {
  group('DriverStanding.fromJson', () {
    test('fromJson mengubah String jadi angka dan membaca data pembalap', () {
      // Contoh satu elemen DriverStandings, diambil dari docs/API.md.
      final json = <String, dynamic>{
        'position': '1',
        'positionText': '1',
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
      };

      final d = DriverStanding.fromJson(json);

      expect(d.position, 1);
      expect(d.points, 427.0);
      expect(d.wins, 10);
      expect(d.permanentNumber, 12);
      expect(d.driverId, 'antonelli');
      expect(d.code, 'ANT');
      expect(d.fullName, 'Andrea Kimi Antonelli');
      expect(d.nationality, 'Italian');
      expect(d.dateOfBirth, '2006-08-25');
      expect(d.constructorName, 'Mercedes');
      expect(d.constructorId, 'mercedes');
      // Foto tidak datang dari Jolpica; diisi belakangan dari media.json.
      expect(d.imageUrl, isNull);
    });

    test('permanentNumber null bila kunci tidak ada, poin desimal terbaca', () {
      final json = <String, dynamic>{
        'position': '20',
        'points': '12.5',
        'wins': '0',
        'Driver': {
          'driverId': 'pembalap_lama',
          'code': 'OLD',
          'givenName': 'Pembalap',
          'familyName': 'Lama',
          'nationality': 'British',
        },
        'Constructors': [
          {'name': 'Williams'},
        ],
      };

      final d = DriverStanding.fromJson(json);

      expect(d.permanentNumber, isNull);
      expect(d.points, 12.5);
      expect(d.dateOfBirth, isNull);
    });

    test('Constructors kosong menghasilkan constructorName "-"', () {
      final json = <String, dynamic>{
        'position': '5',
        'points': '0',
        'wins': '0',
        'Driver': {'driverId': 'x', 'givenName': 'A', 'familyName': 'B'},
        'Constructors': <dynamic>[],
      };

      final d = DriverStanding.fromJson(json);

      expect(d.constructorName, '-');
      expect(d.constructorId, '');
    });

    test('Constructors[0] tanpa constructorId menghasilkan constructorId ""',
        () {
      final json = <String, dynamic>{
        'position': '7',
        'points': '3',
        'wins': '0',
        'Driver': {'driverId': 'y', 'givenName': 'C', 'familyName': 'D'},
        'Constructors': [
          {'name': 'Williams'},
        ],
      };

      final d = DriverStanding.fromJson(json);

      expect(d.constructorName, 'Williams');
      expect(d.constructorId, '');
    });
  });
}
