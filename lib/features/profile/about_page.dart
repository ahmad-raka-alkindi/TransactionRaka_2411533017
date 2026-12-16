// Menampilkan nama, versi, dan deskripsi singkat aplikasi.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tentang Aplikasi',
          style: TextStyle(
            color: context.appText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.appBorder),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: context.appAccentSurface,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/app_logo.jpg',
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Transaction Raka',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Versi 1.0.0',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 18),
                    Text(
                      'Aplikasi pencatatan keuangan sederhana untuk memantau pemasukan, pengeluaran, dompet, dan analisis keuangan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 18),
                    Divider(),
                    SizedBox(height: 12),
                    Text(
                      'Dikembangkan oleh Raka',
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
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
}
