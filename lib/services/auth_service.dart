// Abstraksi autentikasi dan implementasinya menggunakan Firebase Authentication.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Kontrak autentikasi agar halaman tidak bergantung langsung pada Firebase.
abstract interface class AuthService {
  String? get currentUserId;
  String? get currentUserDisplayName;
  String? get currentUserEmail;
  Stream<String?> get userIdChanges;

  Future<void> signIn({required String email, required String password});

  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> updateDisplayName(String name);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> signOut();
}

// Menangani pendaftaran, login, reset kata sandi, dan sesi akun Firebase.
class FirebaseEmailAuthService implements AuthService {
  FirebaseEmailAuthService([FirebaseAuth? firebaseAuth])
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  @override
  String? get currentUserId => _firebaseAuth.currentUser?.uid;

  @override
  String? get currentUserDisplayName => _firebaseAuth.currentUser?.displayName;

  @override
  String? get currentUserEmail => _firebaseAuth.currentUser?.email;

  @override
  Stream<String?> get userIdChanges =>
      _firebaseAuth.authStateChanges().map((user) => user?.uid);

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Firebase tidak mengembalikan pengguna yang dibuat.',
      );
    }
    await user.updateDisplayName(name);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Tidak ada akun yang sedang masuk.',
      );
    }
    await user.updateDisplayName(name);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Akun email tidak ditemukan.',
      );
    }
    // Firebase mewajibkan autentikasi ulang sebelum kredensial dapat diubah.
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: currentPassword),
    );
    await user.updatePassword(newPassword);
  }

  @override
  Future<void> signOut() => _firebaseAuth.signOut();
}

// Membagikan AuthService melalui widget tree tanpa meneruskan parameter berulang.
class AuthServiceScope extends InheritedWidget {
  const AuthServiceScope({
    required this.authService,
    required super.child,
    super.key,
  });

  final AuthService authService;

  static AuthService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AuthServiceScope>();
    assert(scope != null, 'AuthServiceScope is missing from the widget tree.');
    return scope!.authService;
  }

  @override
  bool updateShouldNotify(AuthServiceScope oldWidget) =>
      authService != oldWidget.authService;
}
