import 'package:material_ui/material_ui.dart';

/// Logo + nama aplikasi di atas form Login dan Daftar.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.subtitle});

  /// Teks kecil di bawah nama aplikasi, mis. 'Masuk ke akunmu'.
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // Aset lokal (W2). errorBuilder: bila file logo belum ada,
        // tampilkan ikon sebagai pengganti (tidak crash).
        Image.asset(
          'assets/images/logo.png',
          width: 96,
          height: 96,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.sports_motorsports,
            size: 96,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'GridLap 2002',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: theme.textTheme.bodyMedium),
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
