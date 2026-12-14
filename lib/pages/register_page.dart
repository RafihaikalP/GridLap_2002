import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/auth_background.dart';
import '../widgets/auth_header.dart';

/// Halaman daftar akun baru (W7). Dibuka dari LoginPage (Navigator.push).
///
/// Alur: tombol Daftar → validasi form → AuthService.register → Firebase.
/// Firebase langsung membuat akun baru itu login, jadi AuthGate (di bawah
/// halaman ini) sudah berganti ke HomePage. Halaman ini cukup di-pop.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _loading = false;
  bool _obscure = true;
  String? _errorMessage; // pesan dari AuthException, tampil merah di bawah form

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await context.read<AuthService>().register(
        _emailController.text,
        _passwordController.text,
      );
      if (!mounted) return;
      // Akun dibuat & sudah login → kembali; di bawahnya AuthGate sudah
      // menampilkan HomePage.
      if (Navigator.canPop(context)) Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Tombol mata dipakai dua field password (keduanya ikut _obscure).
    final visibilityButton = IconButton(
      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
      tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
      onPressed: () => setState(() => _obscure = !_obscure),
    );

    return Scaffold(
      backgroundColor: AuthBackground.bottomColor,
      // AppBar transparan di atas gradasi; tombol kembali tetap ada.
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: AuthBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeader(onDark: true),
            const SizedBox(height: 20),
            AuthCard(
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Daftar akun',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Buat akun baru untuk menyimpan favorit',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: authInputDecoration(
                          label: 'Email',
                          icon: Icons.email_outlined,
                        ),
                        validator: validateEmail,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.next,
                        decoration: authInputDecoration(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          suffixIcon: visibilityButton,
                        ),
                        validator: validatePassword,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmController,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!_loading) _submit();
                        },
                        decoration: authInputDecoration(
                          label: 'Konfirmasi password',
                          icon: Icons.lock_outline,
                          suffixIcon: visibilityButton,
                        ),
                        // Harus sama persis dengan isi field Password.
                        validator: (value) => value != _passwordController.text
                            ? 'Konfirmasi password tidak sama'
                            : null,
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          style: TextStyle(color: theme.colorScheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        // null = tombol nonaktif selama proses daftar.
                        onPressed: _loading ? null : _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Daftar'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _loading
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Sudah punya akun? Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
