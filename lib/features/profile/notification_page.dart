// Halaman informasi bahwa notifikasi push belum dikonfigurasi untuk aplikasi ini.
import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Notifikasi',
          style: TextStyle(
            color: context.appText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 52,
                color: context.appMutedText,
              ),
              const SizedBox(height: 14),
              Text(
                'Notifikasi belum tersedia',
                style: TextStyle(
                  color: context.appText,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Aplikasi belum terhubung ke layanan notifikasi. Aktivitas transaksi tetap dapat dilihat di halaman Transaksi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.appMutedText,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
