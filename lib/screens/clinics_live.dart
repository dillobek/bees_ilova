import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'doctors.dart';
import 'live_catalog.dart' show tr, doctorFromApi, doctorSubtitle, doctorPhoto;
import 'records.dart';

// ─── Klinikalar (API: GET /clinics/public/list, shifokorlar — /doctors) ───

String _loc(Object? v) {
  if (v is! Map) return '';
  final uz = v['nameUz']?.toString() ?? '', ru = v['nameRu']?.toString() ?? '';
  return appState.lang == 'RU' && ru.isNotEmpty ? ru : uz;
}

/// Profil → Klinikalar: API rejimida haqiqiy klinikalar, demo rejimda namuna.
Widget clinicsPage() => apiEnabled ? const LiveClinicsScreen() : const ClinicsScreen();

class LiveClinicsScreen extends StatefulWidget {
  const LiveClinicsScreen({super.key});

  @override
  State<LiveClinicsScreen> createState() => _LiveClinicsScreenState();
}

class _LiveClinicsScreenState extends State<LiveClinicsScreen> {
  late Future<List<Map<String, dynamic>>> clinics = api.list('/clinics/public/list');
  String q = '';

  bool _match(Map<String, dynamic> k) {
    if (q.isEmpty) return true;
    final hay = [_loc(k), k['address'], _loc(k['region']), ...(k['specialties'] as List? ?? const []).map(_loc)].join(' ').toLowerCase();
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: clinics,
          builder: (context, snap) {
            final list = (snap.data ?? const <Map<String, dynamic>>[]).where(_match).toList();
            return RefreshIndicator.adaptive(
              onRefresh: () async {
                setState(() { clinics = api.list('/clinics/public/list'); });
                await clinics;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                children: [
                  TopBar(title: tr('Klinikalar', 'Клиники', 'Clinics')),
                  const SizedBox(height: 14),
                  SearchBox(hint: tr('Klinika, hudud yoki mutaxassislik', 'Клиника, регион или специальность', 'Clinic, region or specialty'), onChanged: (v) => setState(() => q = v.toLowerCase().trim())),
                  const SizedBox(height: 14),
                  if (snap.connectionState != ConnectionState.done)
                    const Padding(padding: EdgeInsets.only(top: 60), child: IosLoader())
                  else if (snap.hasError)
                    EmptyState(
                      icon: CupertinoIcons.wifi_exclamationmark,
                      title: tr('Yuklanmadi', 'Не удалось загрузить', 'Could not load'),
                      action: tr('Qayta urinish', 'Повторить', 'Try again'),
                      onAction: () => setState(() { clinics = api.list('/clinics/public/list'); }),
                    )
                  else if (list.isEmpty)
                    EmptyState(icon: CupertinoIcons.building_2_fill, title: tr('Klinika topilmadi', 'Клиники не найдены', 'No clinics found'))
                  else ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(tr('${list.length} ta klinika', '${list.length} клиник', '${list.length} clinics'), style: TextStyle(fontSize: 13, color: c.muted)),
                    ),
                    for (final k in list) _ClinicCard(k),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ClinicLogo extends StatelessWidget {
  const _ClinicLogo(this.clinic, {this.size = 52});
  final Map<String, dynamic> clinic;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = Api.mediaUrl(clinic['logoUrl']);
    final name = _loc(clinic);
    final fallback = Container(
      color: const Color(0xFF30B0C7).withValues(alpha: .14),
      alignment: Alignment.center,
      child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: TextStyle(fontSize: size * .42, fontWeight: FontWeight.w700, color: const Color(0xFF1C8A9C))),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .3),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null ? fallback : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}

class _ClinicCard extends StatelessWidget {
  const _ClinicCard(this.k);
  final Map<String, dynamic> k;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final specs = (k['specialties'] as List? ?? const []).map(_loc).where((s) => s.isNotEmpty).toList();
    final doctors = (k['doctorCount'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tap(
        radius: 18,
        color: c.surf,
        onTap: () => push(context, LiveClinicScreen(k)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _ClinicLogo(k),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_loc(k), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, letterSpacing: -.3)),
                  const SizedBox(height: 2),
                  Text([_loc(k['region']), k['address']].where((s) => s != null && '$s'.isNotEmpty).join(' · '),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
                ]),
              ),
              Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              _chip(c, CupertinoIcons.person_2_fill, tr('$doctors shifokor', '$doctors врачей', '$doctors doctors')),
              if (k['insuranceEnabled'] == true) _chip(c, CupertinoIcons.shield_lefthalf_fill, "Bee's Plus", gold: true),
              for (final s in specs.take(3)) _chip(c, null, s),
              if (specs.length > 3) _chip(c, null, '+${specs.length - 3}'),
            ]),
          ]),
        ),
      ),
    );
  }

  static Widget _chip(BC c, IconData? icon, String text, {bool gold = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: gold ? kYellow.withValues(alpha: .18) : c.bg, borderRadius: BorderRadius.circular(9)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: gold ? const Color(0xFFB38600) : c.muted), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: gold ? const Color(0xFF8A6700) : c.text)),
        ]),
      );
}

class LiveClinicScreen extends StatelessWidget {
  const LiveClinicScreen(this.k, {super.key});
  final Map<String, dynamic> k;

  Future<List<Map<String, dynamic>>> _doctors() async {
    final all = await appState.doctorCatalog();
    return all.where((d) => (d['clinicId'] ?? (d['clinic'] is Map ? d['clinic']['id'] : null))?.toString() == k['id'].toString()).toList();
  }

  void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final phone = k['phone']?.toString().trim() ?? '';
    final specs = (k['specialties'] as List? ?? const []).map(_loc).where((s) => s.isNotEmpty).toList();
    final links = <(IconData, String, String)>[
      if (phone.isNotEmpty) (CupertinoIcons.phone_fill, tr('Qo‘ng‘iroq', 'Позвонить', 'Call'), 'tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}'),
      if ((k['telegramUrl'] ?? '').toString().startsWith('http')) (CupertinoIcons.paperplane_fill, 'Telegram', k['telegramUrl'].toString()),
      if ((k['instagramUrl'] ?? '').toString().startsWith('http')) (CupertinoIcons.camera_fill, 'Instagram', k['instagramUrl'].toString()),
      if ((k['websiteUrl'] ?? '').toString().startsWith('http')) (CupertinoIcons.globe, tr('Sayt', 'Сайт', 'Website'), k['websiteUrl'].toString()),
    ];
    final address = k['address']?.toString().trim() ?? '';
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
          const TopBar(),
          const SizedBox(height: 8),
          Center(child: _ClinicLogo(k, size: 84)),
          const SizedBox(height: 12),
          Text(_loc(k), textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700, letterSpacing: -.7)),
          if (_loc(k['region']).isNotEmpty) Text(_loc(k['region']), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: c.muted)),
          if (links.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(children: [
              for (var i = 0; i < links.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Tap(
                    radius: 14,
                    color: c.surf,
                    onTap: () => _open(links[i].$3),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(children: [
                        Icon(links[i].$1, size: 21, color: const Color(0xFF007AFF)),
                        const SizedBox(height: 4),
                        Text(links[i].$2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF007AFF))),
                      ]),
                    ),
                  ),
                ),
              ],
            ]),
          ],
          const SizedBox(height: 16),
          Section(children: [
            if (address.isNotEmpty)
              MenuRow(CupertinoIcons.location_solid, address, tile: const Color(0xFF34C759), chevron: true,
                  onTap: () => _open('https://maps.google.com/?q=${Uri.encodeComponent('${_loc(k)}, $address')}')),
            if (phone.isNotEmpty) MenuRow(CupertinoIcons.phone_fill, phone, tile: const Color(0xFF007AFF), onTap: () => _open('tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}')),
            if (k['insuranceEnabled'] == true) MenuRow(CupertinoIcons.shield_lefthalf_fill, tr("Bee's Plus qabul qilinadi", 'Принимает Bee’s Plus', 'Accepts Bee’s Plus'), tile: const Color(0xFFD6A000), chevron: false),
          ]),
          if (specs.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
              child: Text(tr('MUTAXASSISLIKLAR', 'СПЕЦИАЛЬНОСТИ', 'SPECIALTIES'), style: TextStyle(fontSize: 12.5, color: c.muted, letterSpacing: .2)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final s in specs) Chip2(s)]),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
            child: Text(tr('SHIFOKORLAR', 'ВРАЧИ', 'DOCTORS'), style: TextStyle(fontSize: 12.5, color: c.muted, letterSpacing: .2)),
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _doctors(),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: IosLoader());
              final list = snap.data ?? const [];
              if (list.isEmpty) {
                return Padding(padding: const EdgeInsets.all(16), child: Text(tr('Shifokorlar hali qo‘shilmagan', 'Врачи пока не добавлены', 'No doctors yet'), style: TextStyle(color: c.muted)));
              }
              return Section(children: [
                for (var i = 0; i < list.length; i++)
                  Builder(builder: (context) {
                    final d = doctorFromApi(list[i], i);
                    return Tap(
                      radius: 0,
                      onTap: () => push(context, DoctorScreen(d)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(children: [
                          Avatar(d.initials, size: 44, color: d.color, photo: doctorPhoto(list[i]['photo'])),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              Text(doctorSubtitle(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
                            ]),
                          ),
                          Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
                        ]),
                      ),
                    );
                  }),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}
