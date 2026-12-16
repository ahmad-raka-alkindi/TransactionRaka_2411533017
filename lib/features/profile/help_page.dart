// Pusat bantuan berisi daftar pertanyaan umum dan jawaban yang dapat dibuka.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  // FAQ disimpan sebagai pasangan pertanyaan-jawaban agar mudah diperbarui.
  final _faqs = const [
    (
      'Bagaimana cara menambah transaksi?',
      'Buka halaman Transaksi, tekan tombol tambah, lalu isi data transaksi dan simpan.',
    ),
    (
      'Bagaimana cara melihat analisis keuangan?',
      'Pilih tab Analisis pada navigasi bawah untuk melihat ringkasan pemasukan dan pengeluaran.',
    ),
    (
      'Apakah data aplikasi tersimpan permanen?',
      'Versi ini menggunakan data contoh pada memori aplikasi. Integrasi penyimpanan permanen dapat ditambahkan pada pengembangan berikutnya.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Pusat Bantuan',
          style: TextStyle(
            color: context.appText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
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
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.appAccentSurface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.support_agent_rounded,
                            color: context.appPrimary,
                            size: 30,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Temukan jawaban atas pertanyaan yang paling sering ditanyakan.',
                              style: TextStyle(
                                color: context.appText,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Pertanyaan umum',
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < _faqs.length; i++)
                      Card(
                        key: Key('faq$i'),
                        margin: const EdgeInsets.only(bottom: 10),
                        color: context.appSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: context.appBorder),
                        ),
                        child: ExpansionTile(
                          title: Text(
                            _faqs[i].$1,
                            style: TextStyle(
                              color: context.appText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          children: [
                            Text(
                              _faqs[i].$2,
                              style: TextStyle(
                                color: context.appMutedText,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
