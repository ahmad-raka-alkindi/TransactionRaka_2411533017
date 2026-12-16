// Halaman beranda: menampilkan ringkasan saldo, aksi cepat, dan transaksi terbaru.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/features/analytics/analytics_page.dart';
import 'package:transactionraka_2411533017/features/profile/notification_page.dart';
import 'package:transactionraka_2411533017/features/profile/profile_page.dart';
import 'package:transactionraka_2411533017/features/transactions/add_transaction_page.dart';
import 'package:transactionraka_2411533017/features/transactions/detail_transaction_page.dart';
import 'package:transactionraka_2411533017/features/transactions/transactions_page.dart';
import 'package:transactionraka_2411533017/services/auth_service.dart';
import 'package:transactionraka_2411533017/services/exchange_rate_service.dart';
import 'package:transactionraka_2411533017/services/finance_transaction_store.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

enum _TransactionFilter { semua, pemasukan, pengeluaran }

// Menghubungkan pengguna ke fitur utama dan ringkasan keuangan.
class DashboardPage extends StatefulWidget {
  const DashboardPage({required this.exchangeRateService, super.key});

  final ExchangeRateService exchangeRateService;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const _maximumSafeIdrAmount = 9007199254740991;

  bool _showBalance = true;
  _TransactionFilter _filter = _TransactionFilter.semua;

  List<FinanceTransaction> get _visibleTransactions {
    // Terapkan filter pilihan sebelum transaksi ditampilkan di beranda.
    final transactions = FinanceTransactionStoreScope.of(context).transactions;
    switch (_filter) {
      case _TransactionFilter.semua:
        return transactions;
      case _TransactionFilter.pemasukan:
        return transactions.where((item) => item.isIncome).toList();
      case _TransactionFilter.pengeluaran:
        return transactions.where((item) => !item.isIncome).toList();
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

  Future<void> _openProfile() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
    if (mounted) setState(() {});
  }

  void _openNotifications() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationPage()));
  }

  Future<void> _openAddTransaction() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            AddTransactionPage(exchangeRateService: widget.exchangeRateService),
      ),
    );
    if (added == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil ditambahkan.')),
      );
    }
  }

  Future<void> _showTransfer() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Transfer antar-dompet'),
        content: const Text(
          'Transfer uang belum terhubung ke bank atau dompet digital. '
          'Tidak ada saldo yang akan dipindahkan.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPayment() async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    // Dialog ini hanya mencatat pembayaran sebagai pengeluaran; tidak mengirim uang.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pembayaran'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pembayaran hanya dicatat di aplikasi; uang tidak dikirim.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('paymentNameField'),
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama pembayaran'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama pembayaran wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('paymentAmountField'),
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jumlah',
                  prefixText: 'Rp ',
                ),
                validator: (value) {
                  final amount = int.tryParse(value?.trim() ?? '');
                  if (amount == null) return 'Jumlah wajib diisi';
                  if (amount <= 0) return 'Jumlah harus lebih dari 0';
                  if (amount > _maximumSafeIdrAmount) {
                    return 'Jumlah melebihi batas yang aman';
                  }
                  return null;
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
            key: const Key('submitPaymentButton'),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Catat pembayaran'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final now = DateTime.now();
      final amount = int.parse(amountController.text.trim());
      final transaction = FinanceTransaction(
        id: now.microsecondsSinceEpoch.toString(),
        title: nameController.text.trim(),
        category: 'Tagihan',
        date:
            '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}',
        dateGroup: 'Hari ini',
        occurredAt: now,
        amount: _formatCurrency(amount),
        icon: Icons.receipt_long_outlined,
        isIncome: false,
      );
      try {
        await FinanceTransactionStoreScope.of(context).add(transaction);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pembayaran dicatat ke riwayat transaksi.'),
            ),
          );
        }
      } on FinanceTransactionStoreException catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message)));
        }
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
      amountController.dispose();
    });
  }

  Future<void> _showExchange() async {
    final amountController = TextEditingController(text: '100');
    // Kurs diambil saat dialog dibuka dan dapat diminta ulang jika gagal.
    var ratesFuture = widget.exchangeRateService.fetchLatestRates();
    var target = 'USD';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Kurs mata uang'),
            content: FutureBuilder<ExchangeRateSnapshot>(
              future: ratesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 110,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(snapshot.error.toString()),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setDialogState(
                          () => ratesFuture = widget.exchangeRateService
                              .fetchLatestRates(),
                        ),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  );
                }

                final rates = snapshot.data!.rates;
                final currencies = rates.keys.toList()..sort();
                if (!rates.containsKey(target)) target = currencies.first;
                final rate = rates[target]!;
                final rawAmount = amountController.text.trim();
                final amount = double.tryParse(rawAmount);
                final isInputValid =
                    RegExp(r'^\d+$').hasMatch(rawAmount) &&
                    amount != null &&
                    amount.isFinite &&
                    amount > 0 &&
                    amount <= _maximumSafeIdrAmount &&
                    amount == amount.truncateToDouble();
                final double? result = amount != null && isInputValid
                    ? amount * rate
                    : null;
                final isResultValid =
                    result != null && result.isFinite && result > 0;
                final formatted =
                    result?.toStringAsFixed(target == 'JPY' ? 0 : 2) ?? '';
                final rateDate = snapshot.data!.date;
                final dateLabel =
                    '${rateDate.day.toString().padLeft(2, '0')}/'
                    '${rateDate.month.toString().padLeft(2, '0')}/'
                    '${rateDate.year}';

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      key: const Key('exchangeAmountField'),
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Nilai (Rp)',
                      ),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: target,
                      decoration: const InputDecoration(
                        labelText: 'Konversi ke',
                      ),
                      items: [
                        for (final currency in currencies)
                          DropdownMenuItem(
                            value: currency,
                            child: Text(currency),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => target = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isResultValid
                          ? '$formatted $target'
                          : 'Masukkan jumlah Rupiah bulat yang valid.',
                      key: const Key('exchangeResult'),
                      style: TextStyle(
                        color: isResultValid
                            ? const Color(0xFF176B52)
                            : context.appMutedText,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '1 $target ≈ Rp ${(1 / rate).toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${snapshot.data!.isFromCache ? 'Cache offline' : 'Frankfurter'} · $dateLabel',
                      key: const Key('exchangeRateSource'),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    if (snapshot.data!.warning != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        snapshot.data!.warning!,
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      ),
    );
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
        backgroundColor: context.appSurface,
        indicatorColor: context.appAccentSurface,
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
    final displayName = AuthServiceScope.of(context).currentUserDisplayName
        ?.trim();
    final firstName = displayName == null || displayName.isEmpty
        ? 'Pengguna'
        : displayName.split(RegExp(r'\s+')).first;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: context.appAccentSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset('assets/images/app_logo.jpg', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, $firstName',
                style: TextStyle(
                  color: context.appText,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Catatan keuangan pribadimu',
                style: TextStyle(color: context.appMutedText, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _openNotifications,
          tooltip: 'Notifikasi',
          style: IconButton.styleFrom(
            backgroundColor: context.appSurface,
            foregroundColor: context.appText,
            fixedSize: const Size(46, 46),
          ),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    );
  }

  Widget _buildBalanceCard() {
    final transactionStore = FinanceTransactionStoreScope.of(context);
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
                      'SALDO TERCATAT',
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
                    color: context.appSurface,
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
                _showBalance
                    ? _formatCurrency(transactionStore.balance)
                    : 'Rp ••••••••',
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
                      amount: _showBalance
                          ? _formatCurrency(transactionStore.incomeTotal)
                          : '••••••••',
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
                      amount: _showBalance
                          ? _formatCurrency(transactionStore.expenseTotal)
                          : '••••••••',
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

  String _formatCurrency(int amount) {
    final digits = amount.abs().toString();
    final groups = <String>[];
    for (var index = digits.length; index > 0; index -= 3) {
      final start = index - 3 < 0 ? 0 : index - 3;
      groups.insert(0, digits.substring(start, index));
    }
    return '${amount < 0 ? '−' : ''}Rp ${groups.join('.')}';
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: context.appText,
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
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.appBorder),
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
                      style: TextStyle(
                        color: context.appMutedText,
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
                  ? Theme.of(context).colorScheme.onPrimary
                  : context.appMutedText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            selectedColor: Theme.of(context).colorScheme.primary,
            backgroundColor: context.appSurface,
            side: BorderSide(
              color: _filter == filters[index]
                  ? Theme.of(context).colorScheme.primary
                  : context.appBorder,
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
        color: context.appSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        children: [
          for (var index = 0; index < _visibleTransactions.length; index++) ...[
            _buildTransactionTile(_visibleTransactions[index]),
            if (index < _visibleTransactions.length - 1)
              Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: context.appBorder,
              ),
          ],
          if (_visibleTransactions.isEmpty)
            Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada transaksi pada kategori ini.',
                style: TextStyle(color: context.appMutedText, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(FinanceTransaction transaction) {
    final amountColor = transaction.isIncome
        ? const Color(0xFF176B52)
        : context.appText;
    final categoryColor = transaction.isIncome
        ? context.appAccentSurface
        : context.appAlternateSurface;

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
                    style: TextStyle(
                      color: context.appText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.originalAmount == null
                        ? '${transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'} · ${transaction.category} · ${transaction.date}'
                        : '${transaction.originalAmount} · ${transaction.date}',
                    style: TextStyle(color: context.appMutedText, fontSize: 10),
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
        color: context.appAccentSurface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.currency_exchange_rounded,
              color: Color(0xFF176B52),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transaksi multi-mata uang',
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Kurs mata uang dari Frankfurter',
                  style: TextStyle(color: context.appMutedText, fontSize: 11),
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
      style: TextStyle(
        color: context.appText,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
