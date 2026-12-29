import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart' show tr, fmtDay, som;

// ─── Bildirishnomalar (API: GET /users/:id/notifications) ───

final _demoNotifications = <Map<String, dynamic>>[
  {'id': 'd-1', 'title': 'Bee’s Medical’ga xush kelibsiz', 'body': 'Shifokorga navbat oling, jonli navbatni kuzating.', 'readAt': 'x', 'createdAt': DateTime.now().toIso8601String()},
];

Future<List<Map<String, dynamic>>> loadNotifications() async {
  if (!apiEnabled) return _demoNotifications;
  final id = appState.userId, token = appState.accessToken;
  if (id == null || token == null) return const [];
  return api.list('/users/${Uri.encodeComponent(id)}/notifications', token: token);
}

/// O'qilmagan bildirishnomalar soni (bosh sahifadagi qo'ng'iroqcha nuqtasi uchun).
Future<int> unreadNotifications() async {
  try {
    return (await loadNotifications()).where((n) => n['readAt'] == null).length;
  } catch (_) {
    return 0;
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<Map<String, dynamic>>> data = loadNotifications();
  final read = <String>{};

  Future<void> _markRead(Map<String, dynamic> n) async {
    final id = n['id'].toString();
    if (n['readAt'] != null || read.contains(id)) return;
    setState(() => read.add(id));
    if (!apiEnabled) return;
    try {
      await api.patch('/users/${Uri.encodeComponent(appState.userId!)}/notifications/${Uri.encodeComponent(id)}/read', token: appState.accessToken);
      appState.set(() => appState.visitRevision++); // qo'ng'iroqcha nuqtasi yangilansin
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 0), child: TopBar(title: tr('Bildirishnomalar', 'Уведомления', 'Notifications'))),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() { data = loadNotifications(); });
                await data;
              },
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: data,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) return const Center(child: IosLoader());
                  if (snap.hasError) {
                    return ListView(children: [
                      EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: snap.error.toString(), action: tr('Qayta urinish', 'Повторить', 'Try again'),
                          onAction: () => setState(() { data = loadNotifications(); })),
                    ]);
                  }
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return ListView(children: [
                      EmptyState(icon: CupertinoIcons.bell, title: tr('Hozircha bildirishnoma yo‘q', 'Пока уведомлений нет', 'No notifications yet')),
                    ]);
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = list[i];
                      final unread = n['readAt'] == null && !read.contains(n['id'].toString());
                      return Tap(
                        radius: 20,
                        color: c.surf,
                        onTap: () => _markRead(n),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(color: const Color(0xFFFFF6D6), borderRadius: BorderRadius.circular(13)),
                              child: const Icon(CupertinoIcons.bell_fill, size: 19, color: Color(0xFF8A6400)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(n['title']?.toString() ?? '', style: TextStyle(fontSize: 15, fontWeight: unread ? FontWeight.w700 : FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(n['body']?.toString() ?? '', style: TextStyle(fontSize: 13.5, height: 1.35, color: c.muted)),
                                const SizedBox(height: 4),
                                Text(fmtDay(n['createdAt']), style: TextStyle(fontSize: 12, color: c.faint)),
                              ]),
                            ),
                            if (unread) Container(margin: const EdgeInsets.only(left: 8, top: 6), width: 9, height: 9, decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle)),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── To'lovlar: BeCoin hamyoni va tarixi (API: GET /users/:id/becoin) ───

Future<Map<String, dynamic>> loadWallet() async {
  if (!apiEnabled) {
    return {
      'balance': 12500,
      'earned': 20000,
      'spent': 7500,
      'transactions': [
        {'id': 't1', 'amount': 10000, 'type': 'CASHBACK', 'description': 'Ro‘yxatdan o‘tish bonusi', 'createdAt': DateTime.now().subtract(const Duration(days: 30)).toIso8601String()},
        {'id': 't2', 'amount': -7500, 'type': 'PAYMENT', 'description': 'Navbat to‘lovi', 'createdAt': DateTime.now().subtract(const Duration(days: 9)).toIso8601String()},
      ],
    };
  }
  final id = appState.userId, token = appState.accessToken;
  if (id == null || token == null) return const {'balance': 0, 'transactions': []};
  return api.getMap('/users/${Uri.encodeComponent(id)}/becoin', token: token);
}

String _txLabel(Map<String, dynamic> t) {
  final d = t['description']?.toString().trim() ?? '';
  if (d.isNotEmpty) return d;
  return switch (t['type']) {
    'CASHBACK' => tr('Keshbek', 'Кэшбэк', 'Cashback'),
    'REFUND' => tr('Qaytarildi', 'Возврат', 'Refund'),
    'PAYMENT' => tr('To‘lov', 'Оплата', 'Payment'),
    'PURCHASE' => tr('BeCoin sotib olindi', 'Покупка BeCoin', 'BeCoin purchase'),
    _ => tr('Hamyon amaliyoti', 'Операция', 'Wallet operation'),
  };
}

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  late Future<Map<String, dynamic>> data = loadWallet();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<Map<String, dynamic>>(
          future: data,
          builder: (context, snap) {
            final w = snap.data;
            final tx = ((w?['transactions'] as List?) ?? const []).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
            return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 120), children: [
              TopBar(title: tr('To‘lovlar', 'Платежи', 'Payments')),
              const SizedBox(height: 12),
              if (snap.connectionState != ConnectionState.done)
                const Padding(padding: EdgeInsets.all(30), child: IosLoader())
              else if (snap.hasError)
                EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: snap.error.toString(), action: tr('Qayta urinish', 'Повторить', 'Try again'),
                    onAction: () => setState(() { data = loadWallet(); }))
              else ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(26)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('BeCoin balansi', 'Баланс BeCoin', 'BeCoin balance'), style: const TextStyle(fontSize: 13.5, color: Color(0xFFA8A8A0))),
                    const SizedBox(height: 4),
                    Text(som((w!['balance'] as num?) ?? 0), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1, color: kYellow)),
                    const SizedBox(height: 8),
                    Text(tr('Qabul, obuna va xizmatlar uchun ishlatiladi. Bekor qilingan navbat puli shu yerga qaytadi.',
                            'Для оплаты приёмов, подписок и услуг. Деньги за отменённые записи возвращаются сюда.',
                            'Pays for visits, plans and services. Refunds for cancelled visits land here.'),
                        style: const TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFFD9D7CF))),
                  ]),
                ),
                const SizedBox(height: 20),
                Text(tr('Tarix', 'История', 'History'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.4)),
                const SizedBox(height: 10),
                if (tx.isEmpty)
                  EmptyState(icon: CupertinoIcons.creditcard, title: tr('Hozircha amaliyotlar yo‘q', 'Операций пока нет', 'No transactions yet'))
                else
                  Container(
                    decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(22)),
                    child: Column(children: [
                      for (var i = 0; i < tx.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          decoration: BoxDecoration(border: i == tx.length - 1 ? null : Border(bottom: BorderSide(color: c.line.withValues(alpha: .7)))),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(_txLabel(tx[i]), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                Text(fmtDay(tx[i]['createdAt'], relative: false), style: TextStyle(fontSize: 12.5, color: c.muted)),
                              ]),
                            ),
                            Builder(builder: (_) {
                              final a = (tx[i]['amount'] as num?) ?? 0;
                              return Text('${a > 0 ? '+' : '−'}${som(a.abs())}',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: a > 0 ? c.ok : c.text));
                            }),
                          ]),
                        ),
                    ]),
                  ),
              ],
            ]);
          },
        ),
      ),
    );
  }
}
