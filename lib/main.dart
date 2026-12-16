// Titik masuk aplikasi: menyiapkan Firebase, tema, layanan, dan alur autentikasi.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/firebase_options.dart';
import 'package:transactionraka_2411533017/features/dashboard/dashboard_page.dart';
import 'package:transactionraka_2411533017/services/auth_service.dart';
import 'package:transactionraka_2411533017/services/exchange_rate_service.dart';
import 'package:transactionraka_2411533017/services/finance_transaction_store.dart';
import 'package:transactionraka_2411533017/services/wallet_store.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase harus siap sebelum widget aplikasi mulai menggunakan layanannya.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FrankfurterExchangeRateService.clearLocalCache();
  runApp(const MyApp(useCloudStores: true));
}

// Menyediakan konfigurasi utama dan membagikan layanan ke seluruh halaman.
class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.authService,
    this.exchangeRateService,
    this.useCloudStores = false,
  });

  final AuthService? authService;
  final ExchangeRateService? exchangeRateService;
  final bool useCloudStores;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _themeMode = ValueNotifier(ThemeMode.light);
  late final AuthService _authService =
      widget.authService ?? FirebaseEmailAuthService();
  late final FrankfurterExchangeRateService? _ownedExchangeRateService =
      widget.exchangeRateService == null
      ? FrankfurterExchangeRateService(cacheLocally: !widget.useCloudStores)
      : null;
  late final ExchangeRateService _exchangeRateService =
      widget.exchangeRateService ?? _ownedExchangeRateService!;
  late final _financeTransactionStore = FinanceTransactionStore(
    firestore: widget.useCloudStores ? FirebaseFirestore.instance : null,
  );
  late final _walletStore = WalletStore(
    firestore: widget.useCloudStores ? FirebaseFirestore.instance : null,
  );
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<String>? _transactionWriteErrors;
  StreamSubscription<String>? _walletWriteErrors;

  @override
  void initState() {
    super.initState();
    _transactionWriteErrors = _financeTransactionStore.writeErrors.listen(
      _showStorageError,
    );
    _walletWriteErrors = _walletStore.writeErrors.listen(_showStorageError);
  }

  void _showStorageError(String message) {
    _scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    unawaited(_transactionWriteErrors?.cancel());
    unawaited(_walletWriteErrors?.cancel());
    _themeMode.dispose();
    _ownedExchangeRateService?.dispose();
    _financeTransactionStore.dispose();
    _walletStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF176B52);

    // Scope membuat layanan dan pengaturan tema dapat diakses dari halaman turunannya.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (context, themeMode, _) => ThemeModeScope(
        notifier: _themeMode,
        child: AuthServiceScope(
          authService: _authService,
          child: ExchangeRateServiceScope(
            exchangeRateService: _exchangeRateService,
            child: FinanceTransactionStoreScope(
              store: _financeTransactionStore,
              child: WalletStoreScope(
                store: _walletStore,
                child: MaterialApp(
                  scaffoldMessengerKey: _scaffoldMessengerKey,
                  title: 'Transaction Raka',
                  debugShowCheckedModeBanner: false,
                  themeMode: themeMode,
                  theme: _buildTheme(
                    brightness: Brightness.light,
                    primaryColor: primaryColor,
                  ),
                  darkTheme: _buildTheme(
                    brightness: Brightness.dark,
                    primaryColor: primaryColor,
                  ),
                  home: const AppEntryPage(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  ThemeData _buildTheme({
    required Brightness brightness,
    required Color primaryColor,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
      primary: isDark ? const Color(0xFF70D0A7) : primaryColor,
      surface: isDark ? const Color(0xFF141B18) : Colors.white,
    );
    final borderColor = isDark
        ? const Color(0xFF34433B)
        : const Color(0xFFE2E9E3);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF101613)
          : const Color(0xFFF5F7F4),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF202A25) : const Color(0xFFF7F9F7),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }
}

class ThemeModeScope extends InheritedNotifier<ValueNotifier<ThemeMode>> {
  const ThemeModeScope({
    required ValueNotifier<ThemeMode> notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static ValueNotifier<ThemeMode> of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'ThemeModeScope is missing from the widget tree.');
    return scope!.notifier!;
  }
}

// Memilih halaman login atau beranda berdasarkan perubahan status autentikasi.
class AppEntryPage extends StatefulWidget {
  const AppEntryPage({super.key});

  @override
  State<AppEntryPage> createState() => _AppEntryPageState();
}

class _AppEntryPageState extends State<AppEntryPage> {
  AuthService? _authService;
  Stream<String?>? _authChanges;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authService = AuthServiceScope.of(context);
    if (identical(_authService, authService)) return;
    _authService = authService;
    _authChanges = authService.userIdChanges;
  }

  @override
  Widget build(BuildContext context) {
    // StreamBuilder memperbarui tampilan otomatis saat pengguna masuk atau keluar.
    return StreamBuilder<String?>(
      stream: _authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          if (AuthServiceScope.of(context).currentUserId == null) {
            return const LoginPage();
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Status akun gagal dimuat: ${snapshot.error}'),
            ),
          );
        }
        final userId = snapshot.data;
        return userId == null
            ? const LoginPage()
            : _AuthenticatedHome(key: ValueKey(userId), userId: userId);
      },
    );
  }
}

class _AuthenticatedHome extends StatefulWidget {
  const _AuthenticatedHome({required this.userId, super.key});

  final String userId;

  @override
  State<_AuthenticatedHome> createState() => _AuthenticatedHomeState();
}

class _AuthenticatedHomeState extends State<_AuthenticatedHome> {
  Future<void>? _loadFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Muat data hanya sekali untuk akun yang sedang aktif.
    _loadFuture ??= FinanceTransactionStoreScope.of(context)
        .loadForUser(widget.userId);
  }

  Future<void> _retryLoading() async {
    setState(() {
      _loadFuture = FinanceTransactionStoreScope.of(context)
          .loadForUser(widget.userId);
    });
  }

  Future<void> _signOut() async {
    try {
      await AuthServiceScope.of(context).signOut();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal keluar dari sesi: ${error.message ?? error.code}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Data akun gagal dimuat: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _retryLoading,
                      child: const Text('Coba lagi'),
                    ),
                    TextButton(
                      onPressed: _signOut,
                      child: const Text('Keluar dari sesi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return DashboardPage(
          exchangeRateService: ExchangeRateServiceScope.of(context),
        );
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Cegah pengiriman ganda dan autentikasi hanya setelah validasi form lolos.
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final authService = AuthServiceScope.of(context);
      await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final userId = authService.currentUserId;
      if (userId == null) {
        throw const FinanceTransactionStoreException(
          'Akun berhasil masuk, tetapi identitas akun tidak tersedia.',
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) _showMessage(_authenticationErrorMessage(error));
    } on FinanceTransactionStoreException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _authenticationErrorMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Format email tidak valid.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email atau kata sandi salah.',
      'email-already-in-use' => 'Email sudah terdaftar.',
      'weak-password' =>
        'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.',
      'operation-not-allowed' =>
        'Aktifkan metode Email/Password di Firebase Authentication.',
      'too-many-requests' =>
        'Terlalu banyak percobaan. Coba lagi beberapa saat.',
      'network-request-failed' =>
        'Tidak dapat terhubung. Periksa koneksi internet Anda.',
      'user-disabled' => 'Akun ini telah dinonaktifkan.',
      _ =>
        error.message == null
            ? 'Autentikasi gagal (${error.code}).'
            : 'Autentikasi gagal: ${error.message}',
    };
  }

  Future<void> _showForgotPassword() async {
    final emailController = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lupa kata sandi'),
        content: TextField(
          key: const Key('resetEmailField'),
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.mail_outline_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('sendResetButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kirim tautan'),
          ),
        ],
      ),
    );
    if (sent == true && mounted) {
      final email = emailController.text.trim();
      if (email.isEmpty) {
        _showMessage('Masukkan email untuk menerima tautan reset.');
      } else {
        try {
          await AuthServiceScope.of(context)
              .sendPasswordResetEmail(email: email);
          if (mounted) _showMessage('Tautan reset dikirim ke $email.');
        } on FirebaseAuthException catch (error) {
          if (mounted) _showMessage(_authenticationErrorMessage(error));
        }
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      emailController.dispose();
    });
  }

  Future<void> _showRegister() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final registered = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Daftar akun'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('registerNameField'),
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('registerEmailField'),
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('registerPasswordField'),
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata sandi'),
                validator: (value) => value == null || value.length < 6
                    ? 'Minimal 6 karakter'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('submitRegisterButton'),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Daftar'),
          ),
        ],
      ),
    );
    if (registered == true && mounted) {
      try {
        final authService = AuthServiceScope.of(context);
        await authService.createAccount(
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          password: passwordController.text,
        );
        final userId = authService.currentUserId;
        if (userId == null) {
          throw const FinanceTransactionStoreException(
            'Akun dibuat, tetapi identitas akun tidak tersedia.',
          );
        }
      } on FirebaseAuthException catch (error) {
        if (mounted) _showMessage(_authenticationErrorMessage(error));
      } on FinanceTransactionStoreException catch (error) {
        if (mounted) _showMessage(error.message);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
      emailController.dispose();
      passwordController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 232,
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF218363), Color(0xFF10543F)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -54,
                          top: -94,
                          child: Container(
                            width: 210,
                            height: 210,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 48,
                          bottom: -132,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: context.appSurface,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.asset(
                                    'assets/images/app_logo.jpg',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 11),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Transaction Raka',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'KEUANGAN PRIBADI',
                                      style: TextStyle(
                                        color: Color(0xFFCBE5D8),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Spacer(),
                            const Text(
                              'Keuangan lebih\nteratur, setiap hari.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'Catat, pantau, dan rencanakan keuanganmu.',
                              style: TextStyle(
                                color: Color(0xFFD8EAE1),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Form(
                    key: _formKey,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                      decoration: BoxDecoration(
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: context.appBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0D20382D),
                            blurRadius: 24,
                            offset: Offset(0, 9),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 5),
                          Text(
                            'Masuk untuk melanjutkan ke akunmu.',
                            style: TextStyle(
                              color: context.appMutedText,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Email',
                            style: TextStyle(
                              color: context.appText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 7),
                          TextFormField(
                            key: const Key('emailField'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              hintText: ' ',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (email.isEmpty) return 'Email wajib diisi';
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(email)) {
                                return 'Masukkan alamat email yang valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Kata sandi',
                            style: TextStyle(
                              color: context.appText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 7),
                          TextFormField(
                            key: const Key('passwordField'),
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: 'Masukkan kata sandi',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Tampilkan kata sandi'
                                    : 'Sembunyikan kata sandi',
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Kata sandi wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Spacer(),
                              TextButton(
                                onPressed: _showForgotPassword,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Lupa kata sandi?',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary,
                                foregroundColor: Theme.of(context)
                                    .colorScheme
                                    .onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Masuk'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun?',
                                style: TextStyle(
                                  color: context.appMutedText,
                                  fontSize: 13,
                                ),
                              ),
                              TextButton(
                                onPressed: _showRegister,
                                child: const Text(
                                  'Daftar',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: context.appPrimary,
                        size: 15,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Akses akunmu dengan aman',
                        style: TextStyle(
                          color: context.appMutedText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
