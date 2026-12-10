import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final _wallets = <_Wallet>[
    const _Wallet(
      name: 'Dompet Utama',
      type: 'Tunai',
      balance: 'Rp 8.290.000',
      active: true,
    ),
    const _Wallet(
      name: 'Tabungan',
      type: 'Bank',
      balance: 'Rp 12.500.000',
      active: false,
    ),
  ];

  Future<void> _addWallet() async {
    final nameController = TextEditingController();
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
                      controller: nameController,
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
      setState(() {
        _wallets.add(
          _Wallet(
            name: nameController.text.trim(),
            type: type,
            balance: 'Rp 0',
            active: false,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dompet berhasil ditambahkan.')),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
    });
  }

  void _setActive(int selectedIndex) {
    setState(() {
      for (var i = 0; i < _wallets.length; i++) {
        _wallets[i] = _wallets[i].copyWith(active: i == selectedIndex);
      }
    });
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
                    for (var i = 0; i < _wallets.length; i++) ...[
                      _buildWalletCard(i, _wallets[i]),
                      if (i != _wallets.length - 1) const SizedBox(height: 12),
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

  Widget _buildWalletCard(int index, _Wallet wallet) {
    return Material(
      color: context.appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: wallet.active ? context.appPrimary : context.appBorder,
          width: wallet.active ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('walletItem$index'),
        onTap: () => _setActive(index),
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
                      '${wallet.type} · ${wallet.balance}',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (wallet.active)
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

class _Wallet {
  const _Wallet({
    required this.name,
    required this.type,
    required this.balance,
    required this.active,
  });

  final String name;
  final String type;
  final String balance;
  final bool active;

  _Wallet copyWith({bool? active}) {
    return _Wallet(
      name: name,
      type: type,
      balance: balance,
      active: active ?? this.active,
    );
  }
}
