// Form untuk membuat atau mengedit transaksi, termasuk konversi mata uang ke IDR.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/services/exchange_rate_service.dart';
import 'package:transactionraka_2411533017/services/finance_transaction_store.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({
    required this.exchangeRateService,
    this.transaction,
    super.key,
  });

  final ExchangeRateService exchangeRateService;
  final FinanceTransaction? transaction;

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  bool _isIncome = false;
  bool _isLoadingRate = false;
  bool _isSaving = false;
  String _category = 'Belanja';
  String _currency = 'IDR';
  String? _rateError;
  ExchangeRateSnapshot? _rates;
  Future<ExchangeRateSnapshot>? _ratesFuture;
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
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    if (transaction == null) return;

    // Isi form dari transaksi saat halaman dipakai untuk mengedit data.
    _titleController.text = transaction.title;
    _category = transaction.category;
    _isIncome = transaction.isIncome;
    _selectedDate = transaction.occurredAt;
    _amountController.text = transaction.amountInIdr.toString();
    final original = transaction.originalAmount;
    if (original == null) return;

    final parts = original.split(RegExp(r'\s+'));
    if (parts.length != 2 || !_currencies.contains(parts[1])) return;
    final originalAmount = double.tryParse(parts[0].replaceAll(',', '.'));
    if (originalAmount == null) return;
    _currency = parts[1];
    _amountController.text = originalAmount.toString();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await _loadRates();
    });
  }

  static const _currencies = ['IDR', 'USD', 'EUR', 'JPY', 'SGD', 'MYR'];
  static const _maximumSafeIdrAmount = 9007199254740991;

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

  Future<bool> _loadRates() async {
    // Simpan Future agar beberapa pemanggilan bersamaan memakai permintaan kurs yang sama.
    if (_rates != null) return true;
    final pending = _ratesFuture ??= widget.exchangeRateService
        .fetchLatestRates();
    if (!_isLoadingRate) setState(() => _isLoadingRate = true);
    try {
      final rates = await pending;
      if (!mounted) return false;
      setState(() {
        _rates = rates;
        _rateError = null;
      });
      return true;
    } on ExchangeRateException catch (error) {
      if (!mounted) return false;
      setState(() => _rateError = error.message);
      _ratesFuture = null;
      return false;
    } finally {
      if (mounted) setState(() => _isLoadingRate = false);
    }
  }

  Future<void> _changeCurrency(String? currency) async {
    if (currency == null) return;
    setState(() {
      _currency = currency;
      _rateError = null;
    });
    if (currency != 'IDR') await _loadRates();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    // Nilai mata uang asing dikonversi ke IDR sebelum disimpan sebagai transaksi.
    final originalAmount = double.parse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    setState(() => _isSaving = true);
    try {
      var convertedAmount = originalAmount;
      if (_currency != 'IDR') {
        if (!await _loadRates() || !mounted) return;
        final rate = _rates!.rates[_currency];
        if (rate == null) {
          setState(() => _rateError = 'Kurs $_currency tidak tersedia.');
          return;
        }
        convertedAmount = originalAmount / rate;
      }
      if (!convertedAmount.isFinite ||
          convertedAmount <= 0 ||
          convertedAmount > _maximumSafeIdrAmount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jumlah transaksi berada di luar batas yang aman.'),
          ),
        );
        return;
      }
      final amount = convertedAmount.round();

      final now = DateTime.now();
      final rawOriginalAmount = _amountController.text.trim().replaceAll(
        ',',
        '.',
      );
      final decimalPlaces = rawOriginalAmount.contains('.')
          ? rawOriginalAmount.split('.').last.length
          : 0;
      final originalAmountLabel = _currency == 'JPY'
          ? originalAmount.round().toString()
          : originalAmount.toStringAsFixed(decimalPlaces);
      final isToday =
          _selectedDate.year == now.year &&
          _selectedDate.month == now.month &&
          _selectedDate.day == now.day;

      if (amount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nilai transaksi terlalu kecil.')),
        );
        return;
      }

      // Pertahankan ID ketika mengedit; transaksi baru mendapat ID berbasis waktu.
      final transaction = FinanceTransaction(
        id:
            widget.transaction?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        category: _category,
        date: isToday
            ? '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}'
            : _formatDate(_selectedDate),
        dateGroup: isToday ? 'Hari ini' : _formatDate(_selectedDate),
        occurredAt: isToday ? now : _selectedDate,
        amount: _formatAmount(amount),
        icon: _isIncome
            ? Icons.account_balance_wallet_outlined
            : Icons.shopping_bag_outlined,
        isIncome: _isIncome,
        originalAmount: _currency == 'IDR'
            ? null
            : '$originalAmountLabel $_currency',
      );

      final store = FinanceTransactionStoreScope.of(context);
      if (widget.transaction == null) {
        await store.add(transaction);
      } else {
        await store.update(transaction);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FinanceTransactionStoreException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _isIncome ? _incomeCategories : _expenseCategories;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Text(
          widget.transaction == null ? 'Tambah transaksi' : 'Edit transaksi',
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
                          _buildLabel('Mata uang'),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: const Key('transactionCurrencyField'),
                            initialValue: _currency,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.currency_exchange_rounded),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'IDR',
                                child: Text('IDR · Rupiah'),
                              ),
                              DropdownMenuItem(
                                value: 'USD',
                                child: Text('USD · Dolar AS'),
                              ),
                              DropdownMenuItem(
                                value: 'EUR',
                                child: Text('EUR · Euro'),
                              ),
                              DropdownMenuItem(
                                value: 'JPY',
                                child: Text('JPY · Yen Jepang'),
                              ),
                              DropdownMenuItem(
                                value: 'SGD',
                                child: Text('SGD · Dolar Singapura'),
                              ),
                              DropdownMenuItem(
                                value: 'MYR',
                                child: Text('MYR · Ringgit Malaysia'),
                              ),
                            ],
                            onChanged: _changeCurrency,
                          ),
                          const SizedBox(height: 18),
                          _buildLabel('Jumlah ($_currency)'),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const Key('transactionAmountField'),
                            controller: _amountController,
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: _currency != 'IDR',
                            ),
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              hintText: 'Masukkan jumlah',
                              prefixText: _currency == 'IDR' ? 'Rp ' : null,
                              suffixText: _currency == 'IDR' ? null : _currency,
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              final rawAmount = value?.trim() ?? '';
                              if (!RegExp(r'^\d+(?:[.,]\d+)?$')
                                  .hasMatch(rawAmount)) {
                                return 'Jumlah harus berupa angka yang valid';
                              }
                              final amount = double.tryParse(
                                rawAmount.replaceAll(',', '.'),
                              );
                              if (amount == null) {
                                return 'Jumlah wajib diisi';
                              }
                              if (!amount.isFinite) {
                                return 'Jumlah harus berupa angka yang valid';
                              }
                              if (amount <= 0) {
                                return 'Jumlah harus lebih dari 0';
                              }
                              if (_currency == 'IDR' &&
                                  amount != amount.truncateToDouble()) {
                                return 'Jumlah IDR harus bilangan bulat';
                              }
                              final decimalPlaces =
                                  rawAmount.contains(RegExp(r'[.,]'))
                                  ? rawAmount.split(RegExp(r'[.,]')).last.length
                                  : 0;
                              if (_currency == 'JPY' && decimalPlaces > 0) {
                                return 'Jumlah JPY harus bilangan bulat';
                              }
                              if (_currency != 'IDR' &&
                                  _currency != 'JPY' &&
                                  decimalPlaces > 2) {
                                return 'Maksimal 2 angka di belakang koma';
                              }
                              return null;
                            },
                          ),
                          if (_currency != 'IDR') ...[
                            const SizedBox(height: 12),
                            _buildExchangePreview(),
                          ],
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
                        onPressed: _isSaving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                widget.transaction == null
                                    ? 'Simpan transaksi'
                                    : 'Simpan perubahan',
                                style: const TextStyle(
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

  Widget _buildExchangePreview() {
    if (_isLoadingRate) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('Mengambil kurs terbaru...'),
          ],
        ),
      );
    }

    if (_rateError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_rateError!, style: TextStyle(color: context.appMutedText)),
          TextButton(
            onPressed: () async => _loadRates(),
            child: const Text('Coba muat kurs lagi'),
          ),
        ],
      );
    }

    final snapshot = _rates;
    final rate = snapshot?.rates[_currency];
    if (snapshot == null || rate == null) {
      return Text(
        'Kurs $_currency belum tersedia.',
        style: TextStyle(color: context.appMutedText),
      );
    }

    final rawAmount = _amountController.text.trim();
    final originalAmount = RegExp(r'^\d+(?:[.,]\d+)?$').hasMatch(rawAmount)
        ? double.tryParse(rawAmount.replaceAll(',', '.'))
        : null;
    final convertedValue =
        originalAmount == null ||
            !originalAmount.isFinite ||
            originalAmount <= 0
        ? null
        : originalAmount / rate;
    final convertedAmount =
        convertedValue == null ||
            !convertedValue.isFinite ||
            convertedValue > _maximumSafeIdrAmount
        ? null
        : convertedValue.round();
    final rateDate = snapshot.date;
    final dateLabel =
        '${rateDate.day.toString().padLeft(2, '0')}/'
        '${rateDate.month.toString().padLeft(2, '0')}/'
        '${rateDate.year}';

    return Container(
      key: const Key('transactionExchangePreview'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appAccentSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            convertedAmount == null
                ? 'Masukkan jumlah untuk melihat estimasi.'
                : 'Perkiraan nilai: ${_formatAmount(convertedAmount)}',
            style: TextStyle(
              color: context.appText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${snapshot.isFromCache ? 'Cache offline' : 'Frankfurter'} · $dateLabel',
            style: TextStyle(color: context.appMutedText, fontSize: 12),
          ),
          if (snapshot.warning != null) ...[
            const SizedBox(height: 4),
            Text(
              snapshot.warning!,
              style: TextStyle(color: context.appMutedText, fontSize: 12),
            ),
          ],
        ],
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
