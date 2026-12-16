// Halaman profil untuk pengaturan akun, tampilan, dompet, bantuan, dan keluar.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/features/analytics/analytics_page.dart';
import 'package:transactionraka_2411533017/features/profile/about_page.dart';
import 'package:transactionraka_2411533017/features/profile/help_page.dart';
import 'package:transactionraka_2411533017/features/profile/security_page.dart';
import 'package:transactionraka_2411533017/features/profile/wallet_page.dart';
import 'package:transactionraka_2411533017/features/transactions/transactions_page.dart';
import 'package:transactionraka_2411533017/main.dart';
import 'package:transactionraka_2411533017/services/auth_service.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _name = 'Pengguna';
  String _email = '';
  bool _profileInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profileInitialized) return;
    // Ambil nama dan email akun satu kali saat halaman profil pertama kali dibuat.
    final authService = AuthServiceScope.of(context);
    _name = authService.currentUserDisplayName?.trim().isNotEmpty == true
        ? authService.currentUserDisplayName!.trim()
        : 'Pengguna';
    _email = authService.currentUserEmail ?? '';
    _profileInitialized = true;
  }

  void _openTransactions() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TransactionsPage()));
  }

  void _openAnalytics() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AnalyticsPage()));
  }

  void _openSecurity() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SecurityPage()));
  }

  void _openWallet() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const WalletPage()));
  }

  void _openHelp() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const HelpPage()));
  }

  void _openAbout() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AboutPage()));
  }

  Future<void> _editProfile() async {
    var updatedName = _name;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit profil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('profileNameField'),
                initialValue: _name,
                onChanged: (value) => updatedName = value,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Email akun',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                  helperText: 'Email dikelola melalui verifikasi Firebase.',
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(_email.isEmpty ? 'Email tidak tersedia' : _email),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('saveProfileButton'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (saved != true || !mounted) return;
    // Nama akun disimpan melalui Firebase, sedangkan email hanya ditampilkan.
    updatedName = updatedName.trim();
    if (updatedName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama tidak boleh kosong.')));
      return;
    }

    try {
      await AuthServiceScope.of(context).updateDisplayName(updatedName);
      if (!mounted) return;
      setState(() => _name = updatedName);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final detail = error.message ?? error.code;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui profil: $detail')),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Anda harus masuk kembali untuk mengakses aplikasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('confirmLogoutButton'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB84C4C),
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      try {
        await AuthServiceScope.of(context).signOut();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
      } on FirebaseAuthException catch (error) {
        if (mounted) {
          final detail = error.message ?? error.code;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal keluar dari akun: $detail')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profil',
              style: TextStyle(
                color: context.appText,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Pengaturan akun',
              style: TextStyle(color: context.appMutedText, fontSize: 11),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProfileCard(),
                  const SizedBox(height: 18),
                  _buildAccountSection(),
                  const SizedBox(height: 18),
                  _buildNotificationSection(),
                  const SizedBox(height: 18),
                  _buildAppearanceSection(),
                  const SizedBox(height: 18),
                  _buildSupportSection(),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      key: const Key('logoutButton'),
                      onPressed: _confirmLogout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        'Keluar',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB84C4C),
                        side: const BorderSide(color: Color(0xFFE6B8B8)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 3,
        backgroundColor: context.appSurface,
        indicatorColor: context.appAccentSurface,
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else if (index == 1) {
            _openTransactions();
          } else if (index == 2) {
            _openAnalytics();
          }
        },
        destinations: const [
          NavigationDestination(
            key: Key('nav-home'),
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            key: Key('nav-transactions'),
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Transaksi',
          ),
          NavigationDestination(
            key: Key('nav-analytics'),
            icon: Icon(Icons.insert_chart_outlined_rounded),
            label: 'Analisis',
          ),
          NavigationDestination(
            key: Key('nav-profile'),
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.appBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: context.appAccentSurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.person_rounded,
              color: context.appPrimary,
              size: 34,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name,
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _email,
                  style: TextStyle(color: context.appMutedText, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('editProfileButton'),
            onPressed: _editProfile,
            tooltip: 'Edit profil',
            style: IconButton.styleFrom(
              backgroundColor: context.appSoftSurface,
              foregroundColor: context.appPrimary,
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection() {
    return _buildSettingsCard(
      title: 'Akun',
      children: [
        _buildMenuRow(
          icon: Icons.person_outline_rounded,
          title: 'Informasi pribadi',
          subtitle: 'Nama, email, dan nomor telepon',
          onTap: _editProfile,
        ),
        const Divider(height: 1, indent: 58, endIndent: 14),
        _buildMenuRow(
          icon: Icons.lock_outline_rounded,
          title: 'Keamanan',
          subtitle: 'Kata sandi dan keamanan akun',
          onTap: _openSecurity,
        ),
        const Divider(height: 1, indent: 58, endIndent: 14),
        _buildMenuRow(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Dompet',
          subtitle: 'Label dompet lokal',
          onTap: _openWallet,
        ),
      ],
    );
  }

  Widget _buildNotificationSection() {
    return _buildSettingsCard(
      title: 'Notifikasi',
      children: [
        ListTile(
          leading: _buildMenuIcon(Icons.notifications_outlined),
          title: Text(
            'Pengingat transaksi',
            style: TextStyle(
              color: context.appText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            'Belum tersedia; notifikasi push belum dikonfigurasi.',
            style: TextStyle(color: context.appMutedText, fontSize: 11),
          ),
        ),
        const Divider(height: 1, indent: 58, endIndent: 14),
        ListTile(
          leading: _buildMenuIcon(Icons.summarize_outlined),
          title: Text(
            'Laporan bulanan',
            style: TextStyle(
              color: context.appText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            'Ringkasan tersedia di halaman Analisis.',
            style: TextStyle(color: context.appMutedText, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildAppearanceSection() {
    final themeMode = ThemeModeScope.of(context);
    final isDarkMode = themeMode.value == ThemeMode.dark;

    return _buildSettingsCard(
      title: 'Tampilan',
      children: [
        SwitchListTile(
          key: const Key('darkModeSwitch'),
          value: isDarkMode,
          activeThumbColor: context.appPrimary,
          onChanged: (value) {
            themeMode.value = value ? ThemeMode.dark : ThemeMode.light;
          },
          secondary: _buildMenuIcon(Icons.dark_mode_outlined),
          title: Text(
            'Mode gelap',
            style: TextStyle(
              color: context.appText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            'Gunakan tampilan yang lebih nyaman di kondisi redup',
            style: TextStyle(color: context.appMutedText, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildSupportSection() {
    return _buildSettingsCard(
      title: 'Lainnya',
      children: [
        _buildMenuRow(
          icon: Icons.help_outline_rounded,
          title: 'Pusat bantuan',
          subtitle: 'Pertanyaan yang sering diajukan',
          onTap: _openHelp,
        ),
        const Divider(height: 1, indent: 58, endIndent: 14),
        _buildMenuRow(
          icon: Icons.info_outline_rounded,
          title: 'Tentang aplikasi',
          subtitle: 'Transaction Raka versi 1.0.0',
          onTap: _openAbout,
        ),
      ],
    );
  }

  Widget _buildSettingsCard({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              color: context.appText,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Material(
          color: context.appSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: context.appBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            _buildMenuIcon(icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: context.appText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(color: context.appMutedText, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.appMutedText),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuIcon(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: context.appSoftSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: context.appPrimary, size: 19),
    );
  }
}
//update terbaru raka
