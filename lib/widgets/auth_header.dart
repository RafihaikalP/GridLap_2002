import 'package:material_ui/material_ui.dart';

/// Logo + nama aplikasi di atas form Login dan Daftar.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, this.subtitle, this.onDark = false});

  /// Teks kecil di bawah nama aplikasi (opsional), mis. 'Masuk ke akunmu'.
  final String? subtitle;

  /// true bila diletakkan di atas latar gelap/gradasi → teks putih.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = onDark ? Colors.white : null;
    final iconColor = onDark ? Colors.white : theme.colorScheme.primary;
    return Column(
      children: [
        // Logo bersudut bulat + bayangan lembut.
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            // Aset lokal (W2). errorBuilder: bila file logo belum ada,
            // tampilkan ikon sebagai pengganti (tidak crash).
            child: Image.asset(
              'assets/images/logo.png',
              width: 80,
              height: 80,
              errorBuilder: (context, error, stackTrace) =>
                  Icon(Icons.sports_motorsports, size: 80, color: iconColor),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'GridLap 2002',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: onDark ? Colors.white70 : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// Validasi email bersama untuk Login & Daftar.
/// Mengembalikan pesan error, atau null bila valid.
String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Email wajib diisi';
  // Pola sederhana: ada teks@teks.teks tanpa spasi.
  final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!pattern.hasMatch(email)) return 'Format email tidak valid';
  return null;
}

/// Validasi password: minimal 6 karakter (syarat Firebase).
String? validatePassword(String? value) {
  if (value == null || value.length < 6) return 'Password minimal 6 karakter';
  return null;
}
