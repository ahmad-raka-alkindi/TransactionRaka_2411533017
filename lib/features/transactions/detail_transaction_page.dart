import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';

class DetailTransactionPage extends StatelessWidget {
  const DetailTransactionPage({super.key, required this.transaction});

  final FinanceTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final amountColor = transaction.isIncome
        ? const Color(0xFF176B52)
        : const Color(0xFF26342C);
    final typeLabel = transaction.isIncome ? 'Pemasukan' : 'Pengeluaran';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: const Text(
          'Detail transaksi',
          style: TextStyle(
            color: Color(0xFF1E3029),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE9EDE9)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: transaction.isIncome
                                ? const Color(0xFFE3F1E9)
                                : const Color(0xFFF1F3EF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            transaction.icon,
                            color: const Color(0xFF176B52),
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          transaction.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF1E3029),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${transaction.isIncome ? '+' : '−'}${transaction.amount}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: amountColor,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (transaction.originalAmount != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            transaction.originalAmount!,
                            style: const TextStyle(
                              color: Color(0xFF77847D),
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF3ED),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                color: Color(0xFF176B52),
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Berhasil',
                                style: TextStyle(
                                  color: Color(0xFF176B52),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE9EDE9)),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          'Jenis',
                          typeLabel,
                          Icons.swap_vert_rounded,
                        ),
                        const Divider(
                          height: 1,
                          indent: 64,
                          endIndent: 16,
                          color: Color(0xFFF0F2F0),
                        ),
                        _buildDetailRow(
                          'Kategori',
                          transaction.category,
                          Icons.category_outlined,
                        ),
                        const Divider(
                          height: 1,
                          indent: 64,
                          endIndent: 16,
                          color: Color(0xFFF0F2F0),
                        ),
                        _buildDetailRow(
                          'Tanggal',
                          transaction.dateGroup,
                          Icons.calendar_today_outlined,
                        ),
                        const Divider(
                          height: 1,
                          indent: 64,
                          endIndent: 16,
                          color: Color(0xFFF0F2F0),
                        ),
                        _buildDetailRow(
                          'Waktu',
                          transaction.date.contains('.')
                              ? transaction.date
                              : '12.00',
                          Icons.schedule_outlined,
                        ),
                        const Divider(
                          height: 1,
                          indent: 64,
                          endIndent: 16,
                          color: Color(0xFFF0F2F0),
                        ),
                        _buildDetailRow(
                          'Metode',
                          'Dompet Utama',
                          Icons.account_balance_wallet_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      key: const Key('downloadReceiptButton'),
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Bukti transaksi'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Jenis: $typeLabel'),
                                const SizedBox(height: 8),
                                Text('Nama: ${transaction.title}'),
                                const SizedBox(height: 8),
                                Text('Kategori: ${transaction.category}'),
                                const SizedBox(height: 8),
                                Text('Jumlah: ${transaction.amount}'),
                                const SizedBox(height: 8),
                                Text('Tanggal: ${transaction.dateGroup}'),
                              ],
                            ),
                            actions: [
                              FilledButton(
                                key: const Key('closeReceiptButton'),
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(),
                                child: const Text('Selesai'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: const Text(
                        'Unduh bukti transaksi',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF176B52),
                        side: const BorderSide(color: Color(0xFF176B52)),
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
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF2F6F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF176B52), size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF77847D), fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF26342C),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
