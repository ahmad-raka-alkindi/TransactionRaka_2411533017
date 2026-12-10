import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/features/analytics/analytics_page.dart';
import 'package:transactionraka_2411533017/features/profile/notification_page.dart';
import 'package:transactionraka_2411533017/features/profile/profile_page.dart';
import 'package:transactionraka_2411533017/features/transactions/add_transaction_page.dart';
import 'package:transactionraka_2411533017/features/transactions/detail_transaction_page.dart';
import 'package:transactionraka_2411533017/features/transactions/transactions_page.dart';

enum _TransactionFilter { semua, pemasukan, pengeluaran }

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _showBalance = true;
  _TransactionFilter _filter = _TransactionFilter.semua;

  List<FinanceTransaction> get _visibleTransactions {
    switch (_filter) {
      case _TransactionFilter.semua:
        return sampleTransactions;
      case _TransactionFilter.pemasukan:
        return sampleTransactions.where((item) => item.isIncome).toList();
      case _TransactionFilter.pengeluaran:
        return sampleTransactions.where((item) => !item.isIncome).toList();
    }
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

  void _openProfile() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
  }

  void _openNotifications() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationPage()));
  }

  Future<void> _openAddTransaction() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AddTransactionPage()),
    );
    if (added == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil ditambahkan.')),
      );
    }
  }

  Future<void> _showTransfer() async {
    final amountController = TextEditingController();
    var destination = 'Tabungan';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Transfer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: destination,
              decoration: const InputDecoration(labelText: 'Ke dompet'),
              items: const [
                DropdownMenuItem(value: 'Tabungan', child: Text('Tabungan')),
                DropdownMenuItem(
                  value: 'Dana Darurat',
                  child: Text('Dana Darurat'),
                ),
              ],
              onChanged: (value) => destination = value ?? destination,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('transferAmountField'),
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Jumlah',
                prefixText: 'Rp ',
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
            key: const Key('submitTransferButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Transfer'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Transfer Rp ${amountController.text.trim()} ke $destination berhasil.',
          ),
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      amountController.dispose();
    });
  }

  Future<void> _showPayment() async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pembayaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('paymentNameField'),
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nama pembayaran'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('paymentAmountField'),
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Jumlah',
                prefixText: 'Rp ',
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
            key: const Key('submitPaymentButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Bayar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pembayaran ${nameController.text.trim()} sebesar Rp ${amountController.text.trim()} berhasil.',
          ),
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
      amountController.dispose();
    });
  }

  Future<void> _showExchange() async {
    final amountController = TextEditingController(text: '100');
    var target = 'USD';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final amount = int.tryParse(amountController.text) ?? 0;
          final rate = target == 'USD' ? 16400 : 430;
          final result = amount / rate;
          final formatted = target == 'USD'
              ? result.toStringAsFixed(2)
              : result.toStringAsFixed(0);
          return AlertDialog(
            title: const Text('Kurs mata uang'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('exchangeAmountField'),
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nilai (Rp)'),
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: target,
                  decoration: const InputDecoration(labelText: 'Konversi ke'),
                  items: const [
                    DropdownMenuItem(value: 'USD', child: Text('USD')),
                    DropdownMenuItem(value: 'JPY', child: Text('JPY')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => target = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  '$formatted $target',
                  key: const Key('exchangeResult'),
                  style: const TextStyle(
                    color: Color(0xFF176B52),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed == true) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      amountController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildBalanceCard(),
                  const SizedBox(height: 26),
                  _buildSectionTitle('Akses cepat'),
                  const SizedBox(height: 14),
                  _buildQuickActions(),
                  const SizedBox(height: 28),
                  _buildTransactionHeader(),
                  const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: 8),
                  _buildTransactions(),
                  const SizedBox(height: 20),
                  _buildExchangeCard(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE3F1E9),
        onDestinationSelected: (index) {
          if (index == 1) {
            _openTransactions();
          } else if (index == 2) {
            _openAnalytics();
          } else if (index == 3) {
            _openProfile();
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
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F1E9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/app_logo.jpg',
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, Raka',
                style: TextStyle(
                  color: Color(0xFF1E3029),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Ringkasan keuangan · data contoh',
                style: TextStyle(color: Color(0xFF77847D), fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _openNotifications,
          tooltip: 'Notifikasi',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1E3029),
            fixedSize: const Size(46, 46),
          ),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B765B), Color(0xFF10543F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30176B52),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -56,
            top: -72,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x22FFFFFF), width: 28),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'TOTAL SALDO',
                      style: TextStyle(
                        color: Color(0xFFD2E7DD),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _showBalance = !_showBalance;
                      });
                    },
                    tooltip: _showBalance
                        ? 'Sembunyikan saldo'
                        : 'Tampilkan saldo',
                    visualDensity: VisualDensity.compact,
                    color: Colors.white,
                    icon: Icon(
                      _showBalance
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _showBalance ? 'Rp 8.290.000' : 'Rp ••••••••',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 22),
              const Divider(color: Color(0x33FFFFFF), height: 1),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: _buildBalanceSummary(
                      icon: Icons.south_west_rounded,
                      label: 'Pemasukan',
                      amount: _showBalance ? 'Rp 12.500.000' : '••••••••',
                      iconColor: const Color(0xFFB5F1CF),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 38,
                    color: const Color(0x33FFFFFF),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: _buildBalanceSummary(
                      icon: Icons.north_east_rounded,
                      label: 'Pengeluaran',
                      amount: _showBalance ? 'Rp 4.210.000' : '••••••••',
                      iconColor: const Color(0xFFFFD1C7),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceSummary({
    required IconData icon,
    required String label,
    required String amount,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 15),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(color: Color(0xFFD2E7DD), fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          amount,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFF1E3029),
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildQuickActions() {
    const actions = [
      (Icons.add_rounded, 'Tambah'),
      (Icons.swap_horiz_rounded, 'Transfer'),
      (Icons.receipt_long_outlined, 'Bayar'),
      (Icons.currency_exchange_rounded, 'Kurs'),
    ];

    return Row(
      children: [
        for (final (icon, label) in actions)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                if (label == 'Tambah') {
                  _openAddTransaction();
                } else if (label == 'Transfer') {
                  _showTransfer();
                } else if (label == 'Bayar') {
                  _showPayment();
                } else {
                  _showExchange();
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE9EDE9)),
                      ),
                      child: Icon(
                        icon,
                        color: const Color(0xFF176B52),
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Color(0xFF48574F),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionHeader() {
    return Row(
      children: [
        const Expanded(child: _DashboardSectionTitle('Transaksi terbaru')),
        TextButton(
          onPressed: _openTransactions,
          child: const Text('Lihat semua'),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    const filters = _TransactionFilter.values;
    const labels = ['Semua', 'Pemasukan', 'Pengeluaran'];

    return Row(
      children: [
        for (var index = 0; index < filters.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          ChoiceChip(
            key: Key('filter-${filters[index].name}'),
            label: Text(labels[index]),
            selected: _filter == filters[index],
            onSelected: (_) {
              setState(() {
                _filter = filters[index];
              });
            },
            showCheckmark: false,
            labelStyle: TextStyle(
              color: _filter == filters[index]
                  ? Colors.white
                  : const Color(0xFF66736C),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            selectedColor: const Color(0xFF176B52),
            backgroundColor: Colors.white,
            side: BorderSide(
              color: _filter == filters[index]
                  ? const Color(0xFF176B52)
                  : const Color(0xFFE5EAE5),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTransactions() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9EDE9)),
      ),
      child: Column(
        children: [
          for (var index = 0; index < _visibleTransactions.length; index++) ...[
            _buildTransactionTile(_visibleTransactions[index]),
            if (index < _visibleTransactions.length - 1)
              const Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: Color(0xFFF0F2F0),
              ),
          ],
          if (_visibleTransactions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada transaksi pada kategori ini.',
                style: TextStyle(color: Color(0xFF77847D), fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(FinanceTransaction transaction) {
    final amountColor = transaction.isIncome
        ? const Color(0xFF176B52)
        : const Color(0xFF26342C);
    final categoryColor = transaction.isIncome
        ? const Color(0xFFE3F1E9)
        : const Color(0xFFF1F3EF);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DetailTransactionPage(transaction: transaction),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: categoryColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                transaction.icon,
                color: const Color(0xFF176B52),
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    style: const TextStyle(
                      color: Color(0xFF26342C),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.originalAmount == null
                        ? '${transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'} · ${transaction.category} · ${transaction.date}'
                        : '${transaction.originalAmount} · ${transaction.date}',
                    style: const TextStyle(
                      color: Color(0xFF88938D),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${transaction.isIncome ? '+' : '−'}${transaction.amount}',
              style: TextStyle(
                color: amountColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExchangeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF3ED),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.currency_exchange_rounded,
              color: Color(0xFF176B52),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transaksi multi-mata uang',
                  style: TextStyle(
                    color: Color(0xFF1E3029),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Konversi kurs akan tersedia segera',
                  style: TextStyle(color: Color(0xFF77847D), fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            color: Color(0xFF176B52),
            size: 15,
          ),
        ],
      ),
    );
  }
}

class _DashboardSectionTitle extends StatelessWidget {
  const _DashboardSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFF1E3029),
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
