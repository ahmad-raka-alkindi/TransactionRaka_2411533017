import 'package:flutter/material.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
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
        title: const Text(
          'Pusat Bantuan',
          style: TextStyle(
            color: Color(0xFF1E3029),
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
                        color: const Color(0xFFE3F1E9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.support_agent_rounded,
                            color: Color(0xFF176B52),
                            size: 30,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Temukan jawaban atas pertanyaan yang paling sering ditanyakan.',
                              style: TextStyle(
                                color: Color(0xFF26342C),
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Pertanyaan umum',
                      style: TextStyle(
                        color: Color(0xFF1E3029),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < _faqs.length; i++)
                      Card(
                        key: Key('faq$i'),
                        margin: const EdgeInsets.only(bottom: 10),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE9EDE9)),
                        ),
                        child: ExpansionTile(
                          title: Text(
                            _faqs[i].$1,
                            style: const TextStyle(
                              color: Color(0xFF26342C),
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
                              style: const TextStyle(
                                color: Color(0xFF77847D),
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
