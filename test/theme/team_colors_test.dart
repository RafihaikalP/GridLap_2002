// Unit test warna tim: fungsi murni, tanpa widget.
import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/theme/team_colors.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const teamIds = [
    'mercedes',
    'red_bull',
    'ferrari',
    'mclaren',
    'aston_martin',
    'alpine',
    'williams',
    'rb',
    'haas',
    'audi',
    'cadillac',
  ];

  test('11 tim 2026 punya warna sendiri (bukan warna tidak dikenal)', () {
    for (final id in teamIds) {
      expect(teamColor(id), isNot(kUnknownTeamColor), reason: id);
    }
  });

  test('tidak peka huruf besar/kecil dan spasi', () {
    expect(teamColor(' Ferrari '), kFerrariColor);
  });

  test('ID tidak dikenal atau kosong → kUnknownTeamColor', () {
    expect(teamColor('unknown_team'), kUnknownTeamColor);
    expect(teamColor(''), kUnknownTeamColor);
  });

  test('alias memberi warna yang sama dengan ID utamanya', () {
    expect(teamColor('sauber'), teamColor('audi'));
    expect(teamColor('kick_sauber'), teamColor('audi'));
    expect(teamColor('racing_bulls'), teamColor('rb'));
    expect(teamColor('alphatauri'), teamColor('rb'));
    expect(teamColor('redbull'), teamColor('red_bull'));
  });

  test('ke-11 warna tim berbeda satu sama lain', () {
    final colors = teamIds.map(teamColor).toSet();
    expect(colors.length, teamIds.length);
  });

  test('onTeamColor: putih di atas warna gelap, hitam di atas warna terang', () {
    expect(onTeamColor(const Color(0xFF000000)), Colors.white);
    expect(onTeamColor(const Color(0xFFFFFFFF)), Colors.black);
  });
}
