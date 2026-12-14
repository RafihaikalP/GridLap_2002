import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Latar halaman Login & Daftar: gradasi merah F1 → hitam (warna latar logo).
///
/// Sama di tema terang & gelap karena ini layar "merek". Isi dibungkus
/// SafeArea + SingleChildScrollView, jadi saat keyboard muncul atau HP
/// mendatar, isi bisa digulir (tidak overflow). Bila muat, isi di tengah.
class AuthBackground extends StatelessWidget {
  const AuthBackground({super.key, required this.child});

  static const Color topColor = AppTheme.f1Red;
  static const Color middleColor = Color(0xFF7A0A0A); // merah tua
  static const Color bottomColor = Color(0xFF0C1014); // hitam latar logo

  final Widget child;

  static const double _padding = 24;

  @override
  Widget build(BuildContext context) {
    // Ikon status bar putih agar terbaca di atas latar gelap.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [topColor, middleColor, bottomColor],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SizedBox.expand(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  // Geser layar → keyboard ditutup.
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(_padding),
                  child: ConstrainedBox(
                    // Tinggi minimum = tinggi layar → isi bisa di tengah.
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - _padding * 2,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        // Tidak terlalu lebar di tablet / HP mendatar.
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: child,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu putih/gelap (ikut tema) bersudut 24 tempat form Login & Daftar.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black54,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}

/// Gaya kolom isian bersama: garis tepi membulat + ikon di depan.
InputDecoration authInputDecoration({
  required String label,
  required IconData icon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    suffixIcon: suffixIcon,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}
