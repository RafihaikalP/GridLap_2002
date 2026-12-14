import 'package:firebase_auth/firebase_auth.dart';

/// Error login/daftar yang pesannya sudah ramah pengguna (bahasa Indonesia).
/// Halaman cukup menampilkan `e.message`.
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Pembungkus Firebase Authentication (Email/Password).
///
/// Halaman tidak memanggil FirebaseAuth langsung; semua lewat service ini,
/// sehingga terjemahan error ada di satu tempat.
class AuthService {
  final FirebaseAuth _auth;

  // FirebaseAuth bisa di-inject; di test diganti objek palsu (fake/mock).
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  /// Memancarkan User saat login dan null saat logout.
  /// Didengarkan oleh AuthGate (StreamBuilder) dan main() (ganti uid provider).
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Pengguna yang sedang login, atau null.
  User? get currentUser => _auth.currentUser;

  /// Daftar akun baru. Bila berhasil, Firebase langsung membuat pengguna
  /// itu login (authStateChanges memancarkan User).
  Future<void> register(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(messageFor(e.code));
    }
  }

  /// Login dengan email & password.
  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException('${messageFor(e.code)}\n${e.message}');
    }
  }

  /// Keluar. authStateChanges memancarkan null → AuthGate menampilkan LoginPage.
  Future<void> logout() => _auth.signOut();

  /// Terjemahkan kode error Firebase ke pesan bahasa Indonesia.
  /// Public + static agar bisa diuji langsung di unit test.
  static String messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
        return 'Akun dengan email ini belum terdaftar.';
      case 'wrong-password':
      case 'invalid-credential':
        // Firebase versi baru menggabungkan keduanya menjadi invalid-credential.
        return 'Email atau password salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan login.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'operation-not-allowed':
        return 'Login email/password belum diaktifkan di Firebase.';
      default:
        return 'Terjadi kesalahan($code). Coba lagi.';
    }
  }
}
