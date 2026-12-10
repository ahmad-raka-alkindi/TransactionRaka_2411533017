import 'package:flutter/material.dart';
import 'package:transactionraka_2411533017/theme/app_colors.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final _notifications = [
    const _NotificationItem(
      title: 'Transaksi berhasil dicatat',
      message: 'Belanja Harian sebesar Rp 245.000 telah dicatat.',
      time: '8 menit lalu',
      icon: Icons.receipt_long_rounded,
      unread: true,
    ),
    const _NotificationItem(
      title: 'Laporan bulanan tersedia',
      message: 'Ringkasan keuangan Desember 2026 sudah bisa dilihat.',
      time: '2 jam lalu',
      icon: Icons.summarize_outlined,
      unread: true,
    ),
    const _NotificationItem(
      title: 'Pemasukan diterima',
      message: 'Freelance Project sebesar Rp 1.250.000 masuk ke Dompet Utama.',
      time: 'Kemarin',
      icon: Icons.account_balance_wallet_outlined,
      unread: false,
    ),
  ];

  int get _unreadCount =>
      _notifications.where((notification) => notification.unread).length;

  void _markAllRead() {
    setState(() {
      for (var i = 0; i < _notifications.length; i++) {
        _notifications[i] = _notifications[i].copyWith(unread: false);
      }
    });
  }

  void _toggleRead(int index) {
    setState(() {
      _notifications[index] = _notifications[index].copyWith(
        unread: !_notifications[index].unread,
      );
    });
  }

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
        actions: [
          if (_unreadCount > 0)
            TextButton(
              key: const Key('markAllNotificationsRead'),
              onPressed: _markAllRead,
              child: const Text('Tandai dibaca'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: context.appAccentSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _unreadCount == 0
                        ? 'Semua notifikasi sudah dibaca'
                        : '$_unreadCount notifikasi belum dibaca',
                    key: const Key('notificationUnreadCount'),
                    style: TextStyle(
                      color: context.appPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _notifications.length; i++) ...[
                  _buildNotificationCard(i, _notifications[i]),
                  if (i != _notifications.length - 1)
                    const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(int index, _NotificationItem notification) {
    return Material(
      color: notification.unread
          ? context.appAccentSurface
          : context.appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: notification.unread
              ? context.appAccentBorder
              : context.appBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('notificationItem$index'),
        onTap: () => _toggleRead(index),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(notification.icon, color: context.appPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              color: context.appText,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (notification.unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF176B52),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.message,
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      notification.time,
                      style: TextStyle(
                        color: context.appMutedText,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.unread,
  });

  final String title;
  final String message;
  final String time;
  final IconData icon;
  final bool unread;

  _NotificationItem copyWith({bool? unread}) {
    return _NotificationItem(
      title: title,
      message: message,
      time: time,
      icon: icon,
      unread: unread ?? this.unread,
    );
  }
}
