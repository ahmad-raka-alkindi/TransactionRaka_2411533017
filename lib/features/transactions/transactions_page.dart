import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/features/analytics/analytics_page.dart';
import 'package:transactionraka_2411533017/features/profile/profile_page.dart';
import 'package:transactionraka_2411533017/features/transactions/add_transaction_page.dart';
import 'package:transactionraka_2411533017/features/transactions/detail_transaction_page.dart';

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
    final query = _searchController.text.trim().toLowerCase();
    return sampleTransactions.where((transaction) {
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
    final grouped = <String, List<FinanceTransaction>>{};
    for (final transaction in _filteredTransactions) {
      grouped.putIfAbsent(transaction.dateGroup, () => []).add(transaction);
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
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Transaksi',
              style: TextStyle(
                color: Color(0xFF1E3029),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Riwayat pemasukan & pengeluaran',
              style: TextStyle(color: Color(0xFF77847D), fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('addTransactionButton'),
            onPressed: () async {
              final added = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const AddTransactionPage(),
                ),
              );
              if (added == true && mounted) setState(() {});
            },
            tooltip: 'Tambah transaksi',
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFE3F1E9),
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
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE3F1E9),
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9EDE9)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE3F1E9),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: Color(0xFF176B52),
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DESEMBER 2026',
                  style: TextStyle(
                    color: Color(0xFF77847D),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Semua aktivitas keuangan',
                  style: TextStyle(
                    color: Color(0xFF1E3029),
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
              color: const Color(0xFFF2F6F2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '4 contoh',
              style: TextStyle(
                color: Color(0xFF176B52),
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
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE5EAE5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE5EAE5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF176B52), width: 1.4),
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
              selectedColor: const Color(0xFF176B52),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: _filter == filters[index]
                    ? const Color(0xFF176B52)
                    : const Color(0xFFE5EAE5),
              ),
              labelStyle: TextStyle(
                color: _filter == filters[index]
                    ? Colors.white
                    : const Color(0xFF66736C),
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
        const Expanded(
          child: Text(
            'Daftar transaksi',
            style: TextStyle(
              color: Color(0xFF1E3029),
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          '${_filteredTransactions.length} transaksi',
          style: const TextStyle(color: Color(0xFF77847D), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTransactionList() {
    final groups = _transactionsByDate;
    if (groups.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE9EDE9)),
        ),
        child: const Column(
          children: [
            Icon(Icons.search_off_rounded, color: Color(0xFF9AA59E), size: 34),
            SizedBox(height: 10),
            Text(
              'Transaksi tidak ditemukan',
              style: TextStyle(
                color: Color(0xFF1E3029),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Coba kata kunci atau filter yang lain.',
              style: TextStyle(color: Color(0xFF77847D), fontSize: 12),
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
              style: const TextStyle(
                color: Color(0xFF77847D),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE9EDE9)),
            ),
            child: Column(
              children: [
                for (var index = 0; index < group.value.length; index++) ...[
                  _buildTransactionTile(group.value[index]),
                  if (index < group.value.length - 1)
                    const Divider(
                      height: 1,
                      indent: 72,
                      endIndent: 16,
                      color: Color(0xFFF0F2F0),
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
        : const Color(0xFF26342C);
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
                    ? const Color(0xFFE3F1E9)
                    : const Color(0xFFF1F3EF),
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
                    style: const TextStyle(
                      color: Color(0xFF26342C),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF88938D),
                      fontSize: 11,
                    ),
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
