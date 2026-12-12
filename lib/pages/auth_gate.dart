import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/loading_view.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Penjaga halaman utama (W7): HomePage hanya tampil bila sudah login.
///
/// StreamBuilder mendengarkan authStateChanges():
/// - menunggu event pertama → LoadingView
/// - ada User (login/daftar berhasil) → HomePage
/// - null (belum login / logout) → LoginPage
/// Karena itu Login/Register/Profile tidak perlu menavigasi ke Home atau
/// Login secara manual; cukup ubah status login, layar ikut berganti.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: context.read<AuthService>().authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView(message: 'Memeriksa akun...'));
        }
        if (snapshot.hasData) {
          return const HomePage();
        }
        return const LoginPage();
      },
    );
  }
}
