import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tentang Aplikasi',
          style: TextStyle(
            color: Color(0xFF1E3029),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE9EDE9)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: Color(0xFFE3F1E9),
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
                        color: Color(0xFF1E3029),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Versi 1.0.0',
                      style: TextStyle(color: Color(0xFF77847D), fontSize: 13),
                    ),
                    SizedBox(height: 18),
                    Text(
                      'Aplikasi pencatatan keuangan sederhana untuk memantau pemasukan, pengeluaran, dompet, dan analisis keuangan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF26342C),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 18),
                    Divider(),
                    SizedBox(height: 12),
                    Text(
                      'Dikembangkan oleh Raka',
                      style: TextStyle(color: Color(0xFF77847D), fontSize: 12),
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
