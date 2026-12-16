// Halaman untuk melihat, menambah, dan memilih dompet aktif pada WalletStore.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/services/auth_service.dart';
import 'package:transactionraka_2411533017/services/wallet_store.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  late WalletStore _walletStore;
  List<Wallet> _wallets = const [];
  String? _loadedUserId;
  String? _loadError;
  bool _isLoading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedUserId != null) return;
    // Dengarkan perubahan store agar daftar ikut diperbarui setelah operasi selesai.
    _walletStore = WalletStoreScope.of(context);
    _walletStore.addListener(_handleWalletStoreChanged);
    final userId = AuthServiceScope.of(context).currentUserId;
    if (userId == null) {
      _loadedUserId = '';
      _isLoading = false;
      _loadError = 'Identitas akun tidak tersedia.';
      return;
    }
    _loadedUserId = userId;
    _loadWallets(userId);
  }

  @override
  void dispose() {
    if (_loadedUserId != null) {
      _walletStore.removeListener(_handleWalletStoreChanged);
    }
    super.dispose();
  }

  void _handleWalletStoreChanged() {
    if (!mounted) return;
    setState(() => _wallets = _walletStore.wallets);
  }

  Future<void> _loadWallets(String userId) async {
    try {
      await _walletStore.loadForUser(userId);
      if (!mounted) return;
      setState(() {
        _wallets = _walletStore.wallets;
        _isLoading = false;
        _loadError = null;
      });
    } on WalletStoreException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.message;
      });
    }
  }

  Future<void> _addWallet() async {
    var name = '';
    String type = 'Tunai';
    final formKey = GlobalKey<FormState>();

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tambah dompet'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      key: const Key('walletNameField'),
                      onChanged: (value) => name = value,
                      decoration: const InputDecoration(
                        labelText: 'Nama dompet',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: const Key('walletTypeField'),
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Jenis'),
                      items: const [
                        DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                        DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                        DropdownMenuItem(
                          value: 'E-Wallet',
                          child: Text('E-Wallet'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => type = value);
                        }
                      },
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
                  key: const Key('saveWalletButton'),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (added == true && mounted) {
      try {
        await _walletStore.add(name: name, type: type);
        if (!mounted) return;
        setState(() => _wallets = _walletStore.wallets);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dompet berhasil disimpan.')),
        );
      } on WalletStoreException catch (error) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _setActive(Wallet selectedWallet) async {
    try {
      await _walletStore.setActive(selectedWallet.id);
      if (!mounted) return;
      setState(() => _wallets = _walletStore.wallets);
    } on WalletStoreException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Dompet',
          style: TextStyle(
            color: context.appText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('addWalletButton'),
            onPressed: _addWallet,
            tooltip: 'Tambah dompet',
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.appAccentSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Dompet hanya label lokal. Saldo bank tidak disinkronkan dan transaksi tidak memindahkan uang.',
                        style: TextStyle(
                          color: context.appText,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (_loadError != null)
                      Text(
                        'Gagal memuat dompet: $_loadError',
                        style: TextStyle(color: context.appText),
                      )
                    else
                      for (var i = 0; i < _wallets.length; i++) ...[
                        _buildWalletCard(i, _wallets[i]),
                        if (i != _wallets.length - 1)
                          const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletCard(int index, Wallet wallet) {
    return Material(
      color: context.appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: wallet.isActive ? context.appPrimary : context.appBorder,
          width: wallet.isActive ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('walletItem$index'),
        onTap: () => _setActive(wallet),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.appAccentSurface,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: context.appPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wallet.name,
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      wallet.type,
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (wallet.isActive)
                const Icon(Icons.check_circle_rounded, color: Color(0xFF176B52))
              else
                const Icon(
                  Icons.radio_button_unchecked_rounded,
                  color: Color(0xFF99A49E),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
