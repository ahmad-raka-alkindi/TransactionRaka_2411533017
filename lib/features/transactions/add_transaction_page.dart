import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  bool _isIncome = false;
  String _category = 'Belanja';
  DateTime _selectedDate = DateTime.now();

  final _expenseCategories = const [
    'Belanja',
    'Makanan',
    'Transport',
    'Hiburan',
    'Tagihan',
  ];
  final _incomeCategories = const ['Gaji', 'Freelance', 'Lainnya'];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String _formatAmount(int amount) {
    final digits = amount.toString();
    final groups = <String>[];
    for (var index = digits.length; index > 0; index -= 3) {
      final start = index - 3 < 0 ? 0 : index - 3;
      groups.insert(0, digits.substring(start, index));
    }
    return 'Rp ${groups.join('.')}';
  }

  String _formatDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final amountDigits = _amountController.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final amount = int.tryParse(amountDigits) ?? 0;
    if (amount <= 0) return;

    final now = DateTime.now();
    final isToday =
        _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    sampleTransactions.insert(
      0,
      FinanceTransaction(
        title: _titleController.text.trim(),
        category: _category,
        date: isToday
            ? '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}'
            : _formatDate(_selectedDate),
        dateGroup: isToday ? 'Hari ini' : _formatDate(_selectedDate),
        amount: _formatAmount(amount),
        icon: _isIncome
            ? Icons.account_balance_wallet_outlined
            : Icons.shopping_bag_outlined,
        isIncome: _isIncome,
      ),
    );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final categories = _isIncome ? _incomeCategories : _expenseCategories;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Text(
          'Tambah transaksi',
          style: TextStyle(
            color: context.appText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jenis transaksi',
                            style: TextStyle(
                              color: context.appText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTypeButton(
                                  key: const Key('addIncomeType'),
                                  label: 'Pemasukan',
                                  icon: Icons.south_west_rounded,
                                  selected: _isIncome,
                                  onTap: () {
                                    setState(() {
                                      _isIncome = true;
                                      _category = 'Gaji';
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildTypeButton(
                                  key: const Key('addExpenseType'),
                                  label: 'Pengeluaran',
                                  icon: Icons.north_east_rounded,
                                  selected: !_isIncome,
                                  onTap: () {
                                    setState(() {
                                      _isIncome = false;
                                      _category = 'Belanja';
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: context.appBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Nama transaksi'),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const Key('transactionTitleField'),
                            controller: _titleController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Belanja mingguan',
                              prefixIcon: Icon(Icons.edit_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Nama transaksi wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          _buildLabel('Jumlah'),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const Key('transactionAmountField'),
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              hintText: 'Masukkan jumlah',
                              prefixText: 'Rp ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                            validator: (value) {
                              final digits =
                                  value?.replaceAll(RegExp(r'[^0-9]'), '') ??
                                  '';
                              if (digits.isEmpty) {
                                return 'Jumlah wajib diisi';
                              }
                              if ((int.tryParse(digits) ?? 0) <= 0) {
                                return 'Jumlah harus lebih dari 0';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          _buildLabel('Kategori'),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: const Key('transactionCategoryField'),
                            initialValue: _category,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            items: categories
                                .map(
                                  (category) => DropdownMenuItem(
                                    value: category,
                                    child: Text(category),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _category = value);
                              }
                            },
                          ),
                          const SizedBox(height: 18),
                          _buildLabel('Tanggal'),
                          const SizedBox(height: 8),
                          InkWell(
                            key: const Key('transactionDateField'),
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(14),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.calendar_month_outlined),
                              ),
                              child: Text(_formatDate(_selectedDate)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        key: const Key('submitTransactionButton'),
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Simpan transaksi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: context.appText,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTypeButton({
    required Key key,
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : context.appSoftSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? Theme.of(context).colorScheme.onPrimary
                  : context.appMutedText,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? Theme.of(context).colorScheme.onPrimary
                    : context.appMutedText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
