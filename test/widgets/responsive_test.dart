// Unit test layout responsif (bonus): fungsi murni, tanpa widget.
import 'package:flutter_test/flutter_test.dart';
import 'package:gridlap_2002/widgets/responsive.dart';

void main() {
  group('gridColumnsFor', () {
    test('lebar → jumlah kolom sesuai breakpoint 600 / 840', () {
      expect(gridColumnsFor(360), 2); // HP tegak
      expect(gridColumnsFor(599), 2); // tepat di bawah 600
      expect(gridColumnsFor(600), 3); // batas medium
      expect(gridColumnsFor(800), 3); // HP mendatar
      expect(gridColumnsFor(840), 4); // batas expanded
      expect(gridColumnsFor(1280), 4); // tablet
    });

    test('gridAspectRatioFor: 2 → 0.7, 3 → 0.75, 4 → 0.8', () {
      expect(gridAspectRatioFor(2), 0.7);
      expect(gridAspectRatioFor(3), 0.75);
      expect(gridAspectRatioFor(4), 0.8);
    });
  });
}
