import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth.dart';
import 'plus.dart';
import 'records.dart';

// ─── Profil ─────────────────────────────────────────

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final initials = '${appState.firstName.isEmpty ? '' : appState.firstName[0]}${appState.lastName.isEmpty ? '' : appState.lastName[0]}';
    final phone = appState.phone.length == 9
        ? '+998 ${appState.phone.substring(0, 2)} ${appState.phone.substring(2, 5)} ${appState.phone.substring(5, 7)} ${appState.phone.substring(7)}'
        : '+998 90 123 45 67';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        PageTitle('Profil', trailing: CircleBtn(Icons.settings_outlined, tooltip: 'Sozlamalar', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())))),
        const SizedBox(height: 16),
        Row(children: [
          Avatar(initials.toUpperCase(), size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${appState.firstName} ${appState.lastName}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.4)),
              Text(phone, style: TextStyle(fontSize: 14, color: c.muted)),
            ]),
          ),
          CircleBtn(Icons.edit_outlined, tooltip: 'Tahrirlash', onTap: () => toast(context, 'Tahrirlash — tez kunda')),
        ]),
        const SizedBox(height: 16),
        Tap(
          radius: 20,
          gradient: kGold,
          onTap: () => openPlus(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const BeesMark(height: 30, dark: kInk),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text("Bee's Plus", style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: kInk)),
                  Text(appState.isPlus ? "Faol · keyingi to'lov 15.01" : "${money(350000)} so'm / oy · ulanish", style: const TextStyle(fontSize: 13, color: Color(0xFF4A3A00))),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: kInk),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Section(children: [
          MenuRow(Icons.group_outlined, 'Oila a’zolari', value: '${appState.members.length}', onTap: () => openPlus(context)),
          MenuRow(Icons.description_outlined, 'Tibbiy karta', onTap: () => toast(context, 'Tibbiy karta — tez kunda')),
          MenuRow(Icons.science_outlined, 'Tahlil natijalari', onTap: () => push(context, const LabsScreen())),
          MenuRow(Icons.medication_outlined, 'Retseptlar', onTap: () => push(context, const PrescriptionsScreen())),
          MenuRow(Icons.local_hospital_outlined, 'Klinikalar', onTap: () => push(context, const ClinicsScreen())),
          MenuRow(Icons.account_balance_wallet_outlined, "To'lovlar", value: 'Click', onTap: () => toast(context, "To'lovlar tarixi — tez kunda")),
        ]),
        const SizedBox(height: 12),
        Section(children: [
          MenuRow(Icons.settings_outlined, 'Sozlamalar', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          MenuRow(Icons.support_agent_outlined, 'Yordam', onTap: () => toast(context, 'Yordam — tez kunda')),
        ]),
        const SizedBox(height: 12),
        Section(children: [
          MenuRow(Icons.logout_rounded, 'Chiqish', color: c.danger, onTap: () {
            appState.set(() {
              appState.tab = 0;
              appState.promoShown = false;
            });
            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
          }),
        ]),
      ],
    );
  }
}

// ─── Sozlamalar ─────────────────────────────────────

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _label(BC c, String t) => Padding(
        padding: const EdgeInsets.only(left: 4, top: 18, bottom: 8),
        child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .6, color: c.muted)),
      );

  Widget _toggleRow(String label, bool v, ValueChanged<bool> on) => SizedBox(
        height: 54,
        child: Row(children: [Expanded(child: Text(label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500))), Toggle(value: v, onChanged: on)]),
      );

  Widget _soonRow(BC c, IconData icon, String label) => SizedBox(
        height: 54,
        child: Row(children: [
          Icon(icon, size: 21, color: c.muted),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: c.muted))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(8)),
            child: Text('Tez kunda', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.warn)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final c = context.c;
        const langs = ['UZ', 'EN', 'RU'];
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 24), children: [
              const TopBar(title: 'Sozlamalar'),
              _label(c, 'MAVZU'),
              Seg(
                items: const ["Yorug'", "Qorong'i"],
                value: appState.themeMode == ThemeMode.dark ? 1 : 0,
                onChanged: (v) => appState.set(() => appState.themeMode = v == 1 ? ThemeMode.dark : ThemeMode.light),
              ),
              _label(c, 'TIL'),
              Seg(items: const ["O'zbekcha", 'English', 'Русский'], value: langs.indexOf(appState.lang), onChanged: (v) => appState.set(() => appState.lang = langs[v])),
              _label(c, 'BILDIRISHNOMALAR'),
              Section(children: [
                _toggleRow('Navbat yaqinlashganda', appState.notifyNear, (v) => appState.set(() => appState.notifyNear = v)),
                _toggleRow("Bee's Plus to'lovlari", appState.notifyPlus, (v) => appState.set(() => appState.notifyPlus = v)),
              ]),
              _label(c, 'SALOMATLIK'),
              Section(children: [
                _soonRow(c, Icons.favorite_border_rounded, 'Apple Health'),
                _soonRow(c, Icons.monitor_heart_outlined, 'Health Connect'),
                _soonRow(c, Icons.watch_outlined, 'Fitnes bilaguzuk'),
              ]),
            ]),
          ),
        );
      },
    );
  }
}
