import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data.dart';
import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth.dart';
import 'live_catalog.dart';
import 'live_queue.dart';
import 'shell.dart' show openVisits;
import '../queue_watch.dart';
import 'plus.dart';
import 'inbox.dart';
import 'records.dart';
import 'people.dart';
import 'clinics_live.dart';
import 'help.dart';

// ─── Profil ─────────────────────────────────────────

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
      children: [
        // Bo'lim nomi pastki panelda bor — sahifada takrorlanmaydi. Sozlamalar — pastdagi menyuda.
        const SizedBox(height: 8),
        // Yozilish yoki bekor qilishdan keyin ko'rsatkichlar qayta yuklanadi.
        _ProfileHeader(key: ValueKey(appState.visitRevision)),
        const SizedBox(height: 14),
        Row(children: [
          for (final (icon, color, label, onTap) in <(IconData, Color, String, VoidCallback)>[
            (CupertinoIcons.tickets_fill, const Color(0xFFFF3B30), tr('Navbatlarim', 'Записи', 'Visits'), () => openVisits(context)),
            (CupertinoIcons.dot_radiowaves_left_right, const Color(0xFF34C759), tr('Jonli navbat', 'Очередь', 'Live queue'), () => push(context, const LiveQueueScreen())),
            (CupertinoIcons.lab_flask_solid, const Color(0xFF007AFF), tr('Tahlillar', 'Анализы', 'Tests'),
                () => push(context, apiEnabled ? LivePatientList(title: tr('Tahlillar', 'Анализы', 'Tests'), resource: 'medical-documents', page: true) : const LabsScreen())),
            (CupertinoIcons.capsule_fill, const Color(0xFFFF9500), tr('Retseptlar', 'Рецепты', 'Rx'),
                () => push(context, apiEnabled ? LivePatientList(title: tr('Retseptlar', 'Рецепты', 'Prescriptions'), resource: 'prescriptions', page: true) : const PrescriptionsScreen())),
          ]) ...[
            Expanded(
              child: Tap(
                radius: 16,
                color: c.surf,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
                      child: icon == CupertinoIcons.capsule_fill
                          ? Transform.rotate(angle: -.75, child: Icon(icon, size: 21, color: color))
                          : Icon(icon, size: 21, color: color),
                    ),
                    const SizedBox(height: 7),
                    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ),
            ),
            if (label != tr('Retseptlar', 'Рецепты', 'Rx')) const SizedBox(width: 8),
          ],
        ]),
        if (!appState.isPlus) ...[
          const SizedBox(height: 14),
          Tap(
            radius: 16,
            gradient: kGold,
            onTap: () => openPlus(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(CupertinoIcons.checkmark_shield_fill, color: kYellow, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr("Bee's Plus'ga ulaning", "Подключите Bee's Plus", "Get Bee's Plus"), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: kInk)),
                    Text("${money(plusPrice)} so'm / oy · ${tr('butun oila uchun', 'для всей семьи', 'for the whole family')}", style: const TextStyle(fontSize: 13, color: Color(0xFF4A3A00))),
                  ]),
                ),
                const Icon(CupertinoIcons.chevron_forward, size: 17, color: kInk),
              ]),
            ),
          ),
        ],
        _label(c, tr('Oila va salomatlik', 'Семья и здоровье', 'Family & health')),
        Section(children: [
          MenuRow(CupertinoIcons.person_2_square_stack_fill, tr('Farzandlarim', 'Мои дети', 'My children'), tile: const Color(0xFFFF9500),
                onTap: () => push(context, const _ChildrenScreen())),
          MenuRow(CupertinoIcons.person_3_fill, tr('Oila a’zolari', 'Члены семьи', 'Family'), tile: const Color(0xFF5856D6), value: _familyCount(), onTap: () => openPlus(context)),
          MenuRow(CupertinoIcons.heart_fill, tr('Tibbiy karta', 'Медкарта', 'Medical card'), tile: const Color(0xFFFF2D55), value: tr('Tez kunda', 'Скоро', 'Soon'), onTap: () => toast(context, tr('Tibbiy karta — tez kunda', 'Медкарта — скоро', 'Medical card — coming soon'))),
        ]),
        _label(c, tr("Ko'rinish", 'Оформление', 'Appearance')),
        Section(children: [
          MenuRow(CupertinoIcons.globe, tr('Til', 'Язык', 'Language'), tile: const Color(0xFF007AFF), value: _langName(appState.lang), onTap: () => _pickLang(context)),
          _darkRow(c),
        ]),
        _label(c, tr('Hisob', 'Аккаунт', 'Account')),
        Section(children: [
          MenuRow(CupertinoIcons.building_2_fill, tr('Klinikalar', 'Клиники', 'Clinics'), tile: const Color(0xFF30B0C7), onTap: () => push(context, clinicsPage())),
          MenuRow(CupertinoIcons.creditcard_fill, tr("To'lovlar", 'Платежи', 'Payments'), tile: const Color(0xFF34C759), value: 'BeCoin', onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const PaymentsScreen()))),
          MenuRow(CupertinoIcons.gear_solid, tr('Sozlamalar', 'Настройки', 'Settings'), tile: const Color(0xFF8E8E93), onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SettingsScreen()))),
          MenuRow(CupertinoIcons.question_circle_fill, tr('Yordam', 'Помощь', 'Help'), tile: const Color(0xFF007AFF), onTap: () => push(context, const HelpScreen())),
        ]),
        const SizedBox(height: 20),
        Section(children: [
          Tap(
            radius: 0,
            onTap: () async {
              final ok = await iosConfirm(context, title: tr('Hisobdan chiqasizmi?', 'Выйти из аккаунта?', 'Sign out?'), confirm: tr('Chiqish', 'Выйти', 'Sign out'), cancel: tr('Bekor', 'Отмена', 'Cancel'), destructive: true);
              if (!ok || !context.mounted) return;
              appState.signOut();
              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
            },
            child: SizedBox(height: 46, child: Center(child: Text(tr('Chiqish', 'Выйти', 'Sign out'), style: TextStyle(fontSize: 16.5, color: c.danger)))),
          ),
        ]),
      ],
    );
  }

  /// API rejimida — faol Bee's Plus obunasidagi a'zolar soni (serverdan); obuna bo'lmasa son ko'rsatilmaydi.
  static String? _familyCount() {
    if (!apiEnabled) return '${appState.members.length}';
    final n = appState.isPlus ? appState.plusPersons : null;
    return n == null ? null : '$n';
  }

  static const _langs = ['UZ', 'RU', 'EN'];
  static String _langName(String code) => switch (code) {
        'RU' => 'Русский',
        'EN' => 'English',
        _ => "O'zbekcha",
      };

  static Future<void> _pickLang(BuildContext context) async {
    final picked = await showCupertinoModalPopup<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(tr('Ilova tili', 'Язык приложения', 'App language')),
        actions: [
          for (final l in _langs)
            CupertinoActionSheetAction(
              isDefaultAction: l == appState.lang,
              onPressed: () => Navigator.pop(ctx, l),
              child: Text(_langName(l)),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: Text(tr('Bekor', 'Отмена', 'Cancel'))),
      ),
    );
    if (picked != null && picked != appState.lang) {
      appState.set(() => appState.lang = picked);
      appState.saveSession(); // ilova qayta ochilganda ham shu til
    }
  }

  /// Qorong'i rejim — profilning o'zida, bitta tugma bilan.
  static Widget _darkRow(BC c) {
    final dark = appState.themeMode == ThemeMode.dark;
    void toggle(bool v) {
      appState.set(() => appState.themeMode = v ? ThemeMode.dark : ThemeMode.light);
      appState.saveSession();
    }
    return Tap(
      radius: 0,
      onTap: () => toggle(!dark),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: const Color(0xFF5856D6), borderRadius: BorderRadius.circular(7)),
            child: const Icon(CupertinoIcons.moon_fill, size: 17, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(tr("Qorong'i rejim", 'Тёмная тема', 'Dark mode'), style: TextStyle(fontSize: 16.5, letterSpacing: -.3, color: c.text))),
          Toggle(value: dark, onChanged: toggle),
        ]),
      ),
    );
  }

  static Widget _label(BC c, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 7),
        child: Text(text.toUpperCase(), style: TextStyle(fontSize: 12.5, color: c.muted, letterSpacing: .2)),
      );
}

/// Profil boshi: avatar, ism, telefon va uchta ko'rsatkich (BeCoin, faol navbatlar, kuzatuvlar).
class _ProfileHeader extends StatefulWidget {
  const _ProfileHeader({super.key});

  @override
  State<_ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<_ProfileHeader> {
  late Future<(int?, int)> stats = _load();

  Future<(int?, int)> _load() async {
    if (!apiEnabled) return (12500, appState.ticket == null ? 0 : 1);
    final id = appState.userId, token = appState.accessToken;
    if (id == null || token == null) return (null, 0);
    final uid = Uri.encodeComponent(id);
    final res = await Future.wait<Object?>([
      api.getMap('/users/$uid/becoin', token: token).then<Object?>((m) => m['balance']).catchError((_) => null),
      api.list('/users/$uid/appointments', token: token)
          .then<Object?>((l) => l.where((a) => ['PENDING', 'ACCEPTED', 'PAYMENT_PENDING'].contains(a['status'])).length)
          .catchError((_) => 0),
    ]);
    return ((res[0] as num?)?.toInt(), (res[1] as int?) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final initials = '${appState.firstName.isEmpty ? '' : appState.firstName[0]}${appState.lastName.isEmpty ? '' : appState.lastName[0]}'.toUpperCase();
    final phone = appState.phone.length == 9
        ? '+998 ${appState.phone.substring(0, 2)} ${appState.phone.substring(2, 5)} ${appState.phone.substring(5, 7)} ${appState.phone.substring(7)}'
        : '+998 90 123 45 67';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(22)),
      child: Stack(children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [kYellow.withValues(alpha: .28), kYellow.withValues(alpha: 0)], stops: const [0, .65])),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: appState.isPlus ? kGold : null, color: appState.isPlus ? null : Colors.white.withValues(alpha: .15)),
                child: Avatar(initials, size: 62),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${appState.firstName} ${appState.lastName}', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -.5, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(phone, style: const TextStyle(fontSize: 14, color: Color(0xFF9C9C95))),
                  if (appState.isPlus) ...[
                    const SizedBox(height: 6),
                    const PlusTag(onDark: true),
                  ],
                ]),
              ),
              Tap(
                radius: 100,
                color: Colors.white.withValues(alpha: .1),
                onTap: () => openProfileEditor(context),
                child: const Padding(padding: EdgeInsets.all(9), child: Icon(CupertinoIcons.pencil, size: 18, color: Colors.white)),
              ),
            ]),
            const SizedBox(height: 16),
            FutureBuilder<(int?, int)>(
              future: stats,
              builder: (context, snap) {
                final (coins, visits) = snap.data ?? (null, 0);
                return Row(children: [
                  _stat(CupertinoIcons.bitcoin_circle_fill, coins == null ? '—' : money(coins), 'BeCoin'),
                  const SizedBox(width: 8),
                  _stat(CupertinoIcons.tickets_fill, '$visits', tr('Faol navbat', 'Активные', 'Active visits'), onTap: () => openVisits(context)),
                  const SizedBox(width: 8),
                  _stat(CupertinoIcons.bell_fill, '${queueWatch.follows.length}', tr('Kuzatuv', 'Слежу', 'Following'), onTap: () => push(context, const LiveQueueScreen())),
                ]);
              },
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(IconData icon, String value, String label, {VoidCallback? onTap}) => Expanded(
        child: Tap(
          radius: 14,
          color: Colors.white.withValues(alpha: .08),
          onTap: onTap ?? () => setState(() { stats = _load(); }),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 16, color: kYellow),
              const SizedBox(height: 6),
              Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFF9C9C95))),
            ]),
          ),
        ),
      );
}

class _ChildrenScreen extends StatefulWidget {
  const _ChildrenScreen();

  @override
  State<_ChildrenScreen> createState() => _ChildrenScreenState();
}

class _ChildrenScreenState extends State<_ChildrenScreen> {
  late Future<List<Map<String, dynamic>>> children = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    if (!apiEnabled) return [...demoChildren];
    final id = appState.userId;
    final token = appState.accessToken;
    if (id == null || token == null) return [];
    final payload = await api.getMap('/users/${Uri.encodeComponent(id)}/children-medical', token: token);
    return (payload['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> _addChild() async {
    final added = await openAddChild(context);
    if (added != null && mounted) setState(() { children = _load(); });
  }

  Future<void> _open(Map<String, dynamic> child) async {
    final changed = await Navigator.of(context).push<bool>(CupertinoPageRoute(builder: (_) => ChildScreen(child)));
    if (changed == true && mounted) setState(() { children = _load(); });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        TopBar(title: tr('Farzandlarim', 'Мои дети', 'My children'),
          trailing: CircleBtn(CupertinoIcons.add, tooltip: tr('Farzand qo‘shish', 'Добавить ребёнка', 'Add a child'), onTap: _addChild)),
        const SizedBox(height: 16),
        Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
          future: children,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const IosLoader();
            }
            if (snapshot.hasError) {
              return EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Yuklanmadi', 'Не удалось загрузить', 'Could not load'), action: tr('Qayta urinish', 'Повторить', 'Try again'), onAction: () => setState(() { children = _load(); }));
            }
            final items = snapshot.data ?? [];
            if (items.isEmpty) return EmptyState(icon: CupertinoIcons.person_2, title: tr('Farzandlar ro‘yxati bo‘sh', 'Список детей пуст', 'No children yet'), action: tr('Farzand qo‘shish', 'Добавить ребёнка', 'Add a child'), onAction: _addChild);
            return ListView(children: [
              Section(children: [
                for (final item in items)
                  MenuRow(CupertinoIcons.person_fill, [item['firstName'], item['lastName']].whereType<String>().join(' '), tile: const Color(0xFFFF9500),
                      value: item['birthDate'] == null ? null : ageLabel(item['birthDate']), onTap: () => _open(item)),
              ]),
            ]);
          },
        )),
      ]),
    )),
  );
}

// ─── Sozlamalar ─────────────────────────────────────

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _label(BC c, String t) => Padding(
        padding: const EdgeInsets.only(left: 16, top: 24, bottom: 7),
        child: Text(t, style: TextStyle(fontSize: 13, letterSpacing: -.1, color: c.muted)),
      );

  Widget _toggleRow(String label, bool v, ValueChanged<bool> on) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [Expanded(child: Text(label, style: const TextStyle(fontSize: 16.5, letterSpacing: -.3))), Toggle(value: v, onChanged: on)]),
      );

  Widget _soonRow(BC c, IconData icon, Color tile, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(width: 30, height: 30, decoration: BoxDecoration(color: tile, borderRadius: BorderRadius.circular(7)), child: Icon(icon, size: 18, color: Colors.white)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16.5, letterSpacing: -.3))),
          Text(tr('Tez kunda', 'Скоро', 'Soon'), style: TextStyle(fontSize: 16, color: c.muted)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final c = context.c;
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
              TopBar(title: tr('Sozlamalar', 'Настройки', 'Settings')),
              _label(c, tr('BILDIRISHNOMALAR', 'УВЕДОМЛЕНИЯ', 'NOTIFICATIONS')),
              Section(children: [
                _toggleRow(tr('Navbat yaqinlashganda', 'При приближении записи', 'Upcoming visits'), appState.notifyNear, (v) => appState.set(() => appState.notifyNear = v)),
                _toggleRow(tr("Bee's Plus to'lovlari", 'Платежи Bee’s Plus', 'Bee’s Plus payments'), appState.notifyPlus, (v) => appState.set(() => appState.notifyPlus = v)),
              ]),
              _label(c, tr('SALOMATLIK', 'ЗДОРОВЬЕ', 'HEALTH')),
              Section(children: [
                _soonRow(c, CupertinoIcons.heart_fill, const Color(0xFFFF2D55), 'Apple Health'),
                _soonRow(c, CupertinoIcons.waveform_path_ecg, const Color(0xFF34C759), 'Health Connect'),
                _soonRow(c, CupertinoIcons.clock_fill, const Color(0xFF007AFF), tr('Fitnes bilaguzuk', 'Фитнес-браслет', 'Fitness band')),
              ]),
            ]),
          ),
        );
      },
    );
  }
}
