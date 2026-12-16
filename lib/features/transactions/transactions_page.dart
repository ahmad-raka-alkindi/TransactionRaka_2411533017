// Menampilkan riwayat transaksi dengan pencarian, filter, dan pengelompokan tanggal.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/features/analytics/analytics_page.dart';
import 'package:transactionraka_2411533017/features/profile/profile_page.dart';
import 'package:transactionraka_2411533017/features/transactions/add_transaction_page.dart';
import 'package:transactionraka_2411533017/features/transactions/detail_transaction_page.dart';
import 'package:transactionraka_2411533017/services/exchange_rate_service.dart';
import 'package:transactionraka_2411533017/services/finance_transaction_store.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

enum _TransactionTypeFilter { semua, pemasukan, pengeluaran }

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _searchController = TextEditingController();
  _TransactionTypeFilter _filter = _TransactionTypeFilter.semua;

  List<FinanceTransaction> get _filteredTransactions {
    // Pencarian mencocokkan judul, kategori, dan nominal asal bila tersedia.
    final query = _searchController.text.trim().toLowerCase();
    return FinanceTransactionStoreScope.of(context).transactions.where((
      transaction,
    ) {
      final matchesType = switch (_filter) {
        _TransactionTypeFilter.semua => true,
        _TransactionTypeFilter.pemasukan => transaction.isIncome,
        _TransactionTypeFilter.pengeluaran => !transaction.isIncome,
      };
      final matchesQuery =
          query.isEmpty ||
          transaction.title.toLowerCase().contains(query) ||
          transaction.category.toLowerCase().contains(query) ||
          (transaction.originalAmount?.toLowerCase().contains(query) ?? false);
      return matchesType && matchesQuery;
    }).toList();
  }

  Map<String, List<FinanceTransaction>> get _transactionsByDate {
    // Kelompokkan hasil filter memakai label tanggal untuk menyusun daftar.
    final grouped = <String, List<FinanceTransaction>>{};
    for (final transaction in _filteredTransactions) {
      grouped
          .putIfAbsent(transaction.displayDateGroup, () => [])
          .add(transaction);
    }
    return grouped;
  }

  void _openAnalytics() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AnalyticsPage()));
  }

  void _openProfile() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
              'Transaksi',
              style: TextStyle(
                color: context.appText,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Riwayat pemasukan & pengeluaran',
              style: TextStyle(color: context.appMutedText, fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('addTransactionButton'),
            onPressed: () async {
              final exchangeRateService = ExchangeRateServiceScope.of(context);
              final added = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => AddTransactionPage(
                    exchangeRateService: exchangeRateService,
                  ),
                ),
              );
              if (added == true && mounted) setState(() {});
            },
            tooltip: 'Tambah transaksi',
            style: IconButton.styleFrom(
              backgroundColor: context.appAccentSurface,
              foregroundColor: const Color(0xFF176B52),
            ),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 12),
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
                  _buildPeriodCard(),
                  const SizedBox(height: 22),
                  _buildSearchField(),
                  const SizedBox(height: 16),
                  _buildFilters(),
                  const SizedBox(height: 22),
                  _buildListHeader(),
                  const SizedBox(height: 12),
                  _buildTransactionList(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        backgroundColor: context.appSurface,
        indicatorColor: context.appAccentSurface,
        onDestinationSelected: (index) {
          if (index == 0 && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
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
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transaksi',
          ),
          NavigationDestination(
            key: Key('nav-analytics'),
            icon: Icon(Icons.insert_chart_outlined_rounded),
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

  Widget _buildPeriodCard() {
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
    final now = DateTime.now();
    final transactions = FinanceTransactionStoreScope.of(context).transactions;
    final monthTransactionCount = transactions
        .where(
          (transaction) =>
              transaction.occurredAt.year == now.year &&
              transaction.occurredAt.month == now.month,
        )
        .length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.appBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: context.appAccentSurface,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: Color(0xFF176B52),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${months[now.month - 1].toUpperCase()} ${now.year}',
                  style: TextStyle(
                    color: context.appMutedText,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Transaksi bulan ini',
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: context.appSoftSurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$monthTransactionCount transaksi',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      key: const Key('transactionSearchField'),
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari transaksi atau kategori',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: context.appSurface,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: context.appBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: context.appBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    const filters = _TransactionTypeFilter.values;
    const labels = ['Semua', 'Pemasukan', 'Pengeluaran'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < filters.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            ChoiceChip(
              key: Key('transaction-filter-${filters[index].name}'),
              label: Text(labels[index]),
              selected: _filter == filters[index],
              onSelected: (_) {
                setState(() {
                  _filter = filters[index];
                });
              },
              showCheckmark: false,
              selectedColor: Theme.of(context).colorScheme.primary,
              backgroundColor: context.appSurface,
              side: BorderSide(
                color: _filter == filters[index]
                    ? Theme.of(context).colorScheme.primary
                    : context.appBorder,
              ),
              labelStyle: TextStyle(
                color: _filter == filters[index]
                    ? Theme.of(context).colorScheme.onPrimary
                    : context.appMutedText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildListHeader() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Daftar transaksi',
            style: TextStyle(
              color: context.appText,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          '${_filteredTransactions.length} transaksi',
          style: TextStyle(color: context.appMutedText, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTransactionList() {
    final groups = _transactionsByDate;
    if (groups.isEmpty) {
      final hasTransactions = FinanceTransactionStoreScope.of(context)
          .transactions
          .isNotEmpty;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.appBorder),
        ),
        child: Column(
          children: [
            Icon(
              Icons.search_off_rounded,
              color: context.appMutedText,
              size: 34,
            ),
            SizedBox(height: 10),
            Text(
              hasTransactions
                  ? 'Transaksi tidak ditemukan'
                  : 'Belum ada transaksi',
              style: TextStyle(
                color: context.appText,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 4),
            Text(
              hasTransactions
                  ? 'Coba kata kunci atau filter yang lain.'
                  : 'Tambahkan transaksi untuk mulai melihat riwayat.',
              style: TextStyle(color: context.appMutedText, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 5, bottom: 10),
            child: Text(
              group.key,
              style: TextStyle(
                color: context.appMutedText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.appBorder),
            ),
            child: Column(
              children: [
                for (var index = 0; index < group.value.length; index++) ...[
                  _buildTransactionTile(group.value[index]),
                  if (index < group.value.length - 1)
                    Divider(
                      height: 1,
                      indent: 72,
                      endIndent: 16,
                      color: context.appBorder,
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _buildTransactionTile(FinanceTransaction transaction) {
    final amountColor = transaction.isIncome
        ? const Color(0xFF176B52)
        : context.appText;
    final description = transaction.originalAmount == null
        ? '${transaction.category} · ${transaction.date}'
        : '${transaction.originalAmount} · ${transaction.date}';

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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: transaction.isIncome
                    ? context.appAccentSurface
                    : context.appAlternateSurface,
                borderRadius: BorderRadius.circular(15),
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
                  const SizedBox(height: 5),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.appMutedText, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${transaction.isIncome ? '+' : '−'}${transaction.amount}',
              textAlign: TextAlign.end,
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
}
