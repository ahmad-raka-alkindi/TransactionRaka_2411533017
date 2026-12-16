// Menghitung dan menampilkan ringkasan pemasukan, pengeluaran, serta kategori bulanan.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/features/profile/profile_page.dart';
import 'package:transactionraka_2411533017/features/transactions/transactions_page.dart';
import 'package:transactionraka_2411533017/services/finance_transaction_store.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  DateTime _period = DateTime.now();

  int _amountValue(FinanceTransaction transaction) {
    return transaction.amountInIdr;
  }

  String _formatMonth(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  String _formatCurrency(int amount) {
    final digits = amount.toString();
    final groups = <String>[];
    for (var index = digits.length; index > 0; index -= 3) {
      final start = index - 3 < 0 ? 0 : index - 3;
      groups.insert(0, digits.substring(start, index));
    }
    return 'Rp ${groups.join('.')}';
  }

  void _openTransactions(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TransactionsPage()));
  }

  void _openProfile(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
  }

  Future<void> _selectPeriod() async {
    // Pilihan periode dibatasi pada 12 bulan terakhir.
    final now = DateTime.now();
    final periods = [
      for (var monthOffset = 0; monthOffset < 12; monthOffset++)
        DateTime(now.year, now.month - monthOffset),
    ];
    final selected = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.6,
          child: ListView(
            children: [
              for (final period in periods)
                ListTile(
                  key: Key('period${_formatMonth(period).replaceAll(' ', '')}'),
                  title: Text(_formatMonth(period)),
                  trailing:
                      _period.year == period.year &&
                          _period.month == period.month
                      ? const Icon(Icons.check_circle, color: Color(0xFF176B52))
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(period),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) setState(() => _period = selected);
  }

  @override
  Widget build(BuildContext context) {
    final allTransactions = FinanceTransactionStoreScope.of(context)
        .transactions;
    // Semua statistik di bawah dihitung hanya dari transaksi pada bulan terpilih.
    final transactions = allTransactions.where(
      (transaction) =>
          transaction.occurredAt.year == _period.year &&
          transaction.occurredAt.month == _period.month,
    );
    final incomeTransactions = transactions
        .where((transaction) => transaction.isIncome)
        .toList();
    final expenseTransactions = transactions
        .where((transaction) => !transaction.isIncome)
        .toList();
    final income = incomeTransactions.fold<int>(
      0,
      (total, transaction) => total + _amountValue(transaction),
    );
    final expenses = expenseTransactions.fold<int>(
      0,
      (total, transaction) => total + _amountValue(transaction),
    );
    final totalFlow = income + expenses;
    final netFlow = income - expenses;
    // Jumlahkan pengeluaran tiap kategori untuk menentukan kategori terbesar.
    final expenseByCategory = <String, int>{};
    for (final transaction in expenseTransactions) {
      expenseByCategory.update(
        transaction.category,
        (value) => value + _amountValue(transaction),
        ifAbsent: () => _amountValue(transaction),
      );
    }
    final categories = expenseByCategory.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    final highestExpense = categories.isEmpty ? 0 : categories.first.value;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analisis keuangan',
              style: TextStyle(
                color: context.appText,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 2),
            Text(
              _formatMonth(_period),
              style: TextStyle(color: context.appMutedText, fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('analyticsPeriodButton'),
            onPressed: _selectPeriod,
            tooltip: 'Pilih periode',
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          const SizedBox(width: 8),
        ],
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
                  _buildPeriodLabel(
                    incomeTransactions.length + expenseTransactions.length,
                  ),
                  const SizedBox(height: 16),
                  _buildNetFlowCard(netFlow),
                  const SizedBox(height: 16),
                  _buildIncomeExpenseCards(income, expenses),
                  const SizedBox(height: 24),
                  _buildCashFlowCard(income, expenses, totalFlow),
                  const SizedBox(height: 22),
                  _buildCategorySection(context, categories, highestExpense),
                  const SizedBox(height: 18),
                  _buildDataNote(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 2,
        backgroundColor: context.appSurface,
        indicatorColor: context.appAccentSurface,
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else if (index == 1) {
            _openTransactions(context);
          } else if (index == 3) {
            _openProfile(context);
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
            selectedIcon: Icon(Icons.insert_chart_rounded),
            label: 'Analisis',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodLabel(int transactionCount) {
    return Row(
      children: [
        const Icon(
          Icons.calendar_today_rounded,
          color: Color(0xFF176B52),
          size: 15,
        ),
        const SizedBox(width: 8),
        Text(
          'Ringkasan transaksi tersimpan',
          style: TextStyle(
            color: context.appMutedText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Text(
          '$transactionCount transaksi',
          style: TextStyle(color: context.appMutedText, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildNetFlowCard(int netFlow) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B765B), Color(0xFF10543F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ARUS KAS BERSIH',
                  style: TextStyle(
                    color: Color(0xFFD2E7DD),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _formatCurrency(netFlow),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Total pemasukan dikurangi pengeluaran',
                  style: TextStyle(color: Color(0xFFD2E7DD), fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeExpenseCards(int income, int expenses) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            icon: Icons.south_west_rounded,
            title: 'Pemasukan',
            amount: _formatCurrency(income),
            amountColor: const Color(0xFF176B52),
            iconBackground: context.appAccentSurface,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            icon: Icons.north_east_rounded,
            title: 'Pengeluaran',
            amount: _formatCurrency(expenses),
            amountColor: context.appText,
            iconBackground: context.appAlternateSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required String title,
    required String amount,
    required Color amountColor,
    required Color iconBackground,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: const Color(0xFF176B52), size: 17),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.appMutedText, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: TextStyle(
                color: amountColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashFlowCard(int income, int expenses, int totalFlow) {
    final incomeShare = totalFlow == 0 ? 0.0 : income / totalFlow;
    final expenseShare = totalFlow == 0 ? 0.0 : expenses / totalFlow;
    return _AnalyticsCard(
      title: 'Perbandingan arus kas',
      subtitle: 'Proporsi pemasukan dan pengeluaran',
      child: Column(
        children: [
          Row(
            children: [
              _buildLegendDot(const Color(0xFF176B52), 'Pemasukan'),
              const SizedBox(width: 18),
              _buildLegendDot(const Color(0xFFFFB49F), 'Pengeluaran'),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (incomeShare > 0)
                    Expanded(
                      flex: (incomeShare * 1000).round(),
                      child: const ColoredBox(color: Color(0xFF176B52)),
                    ),
                  if (expenseShare > 0)
                    Expanded(
                      flex: (expenseShare * 1000).round(),
                      child: const ColoredBox(color: Color(0xFFFFB49F)),
                    ),
                  if (totalFlow == 0)
                    Expanded(child: ColoredBox(color: context.appBorder)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _buildFlowAmount('Pemasukan', income, _formatCurrency),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFlowAmount(
                  'Pengeluaran',
                  expenses,
                  _formatCurrency,
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: context.appMutedText, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildFlowAmount(
    String label,
    int amount,
    String Function(int) formatCurrency, {
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: context.appMutedText, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Text(
          formatCurrency(amount),
          style: TextStyle(
            color: context.appText,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySection(
    BuildContext context,
    List<MapEntry<String, int>> categories,
    int highestExpense,
  ) {
    return _AnalyticsCard(
      title: 'Pengeluaran per kategori',
      subtitle: 'Kategori dengan pengeluaran terbesar',
      trailing: TextButton(
        key: const Key('analyticsTransactionsButton'),
        onPressed: () => _openTransactions(context),
        child: const Text('Transaksi'),
      ),
      child: categories.isEmpty
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: 15),
              child: Center(
                child: Text(
                  'Belum ada data pengeluaran.',
                  style: TextStyle(color: context.appMutedText, fontSize: 12),
                ),
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < categories.length; index++) ...[
                  _buildCategoryRow(categories[index], highestExpense),
                  if (index < categories.length - 1) const SizedBox(height: 17),
                ],
              ],
            ),
    );
  }

  Widget _buildCategoryRow(MapEntry<String, int> category, int highestExpense) {
    final ratio = highestExpense == 0 ? 0.0 : category.value / highestExpense;
    final icon = switch (category.key) {
      'Belanja' => Icons.shopping_bag_outlined,
      'Makanan' => Icons.restaurant_outlined,
      'Transport' => Icons.directions_car_outlined,
      'Hiburan' => Icons.movie_outlined,
      'Tagihan' => Icons.receipt_long_outlined,
      _ => Icons.category_outlined,
    };

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: context.appAlternateSurface,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: const Color(0xFF176B52), size: 19),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.key,
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    _formatCurrency(category.value),
                    style: TextStyle(
                      color: context.appText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 5,
                  backgroundColor: context.appAlternateSurface,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF4E9A78)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDataNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appAccentSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFF176B52), size: 19),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Analisis dihitung dari catatan transaksi di perangkat, bukan saldo rekening bank.',
              style: TextStyle(
                color: context.appMutedText,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}
