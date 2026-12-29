import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'doctors.dart';

void push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon, {this.bg, this.fg, this.size = 46});
  final IconData icon;
  final Color? bg, fg;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg ?? context.c.surf, borderRadius: BorderRadius.circular(size * .33)),
        child: Icon(icon, size: size * .48, color: fg ?? context.c.text),
      );
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {required this.bg, required this.fg, this.icon});
  final String text;
  final Color bg, fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg))),
        ]),
      );
}

Widget _sectionLabel(BuildContext context, String t) => Padding(
      padding: const EdgeInsets.only(left: 4, top: 20, bottom: 10),
      child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .6, color: context.c.muted)),
    );

// ═══ TAHLILLAR ══════════════════════════════════════

class LabsScreen extends StatelessWidget {
  const LabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pending = labs.where((l) => !l.ready).toList();
    final ready = labs.where((l) => l.ready).toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 24), children: [
          const TopBar(title: 'Tahlillar'),
          for (final l in pending) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(22)),
              child: Row(children: [
                const _IconBox(CupertinoIcons.hourglass, bg: Color(0x24F5B800), fg: kYellow),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                    const SizedBox(height: 2),
                    Text('Tayyorlanmoqda', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.heroMuted)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('~2 soat', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kYellow)),
                  Text('xabar beramiz', style: TextStyle(fontSize: 11.5, color: c.heroMuted)),
                ]),
              ]),
            ),
          ],
          _sectionLabel(context, 'NATIJALAR'),
          for (final l in ready)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                radius: 20,
                color: c.surf,
                onTap: () => push(context, LabDetailScreen(l)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    _IconBox(CupertinoIcons.lab_flask, bg: c.bg),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('${l.date} · ${l.clinic.replaceFirst('Bees Clinic ', '')}', style: TextStyle(fontSize: 13, color: c.muted)),
                        const SizedBox(height: 6),
                        l.abnormal == 0
                            ? _Pill('Me’yorda', bg: c.okBg, fg: c.ok, icon: CupertinoIcons.checkmark)
                            : _Pill('${l.abnormal} ta ko‘rsatkich e’tibor talab', bg: c.warnBg, fg: c.warn, icon: CupertinoIcons.exclamationmark_circle),
                      ]),
                    ),
                    Icon(CupertinoIcons.chevron_forward, color: c.muted),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class LabDetailScreen extends StatelessWidget {
  const LabDetailScreen(this.lab, {super.key});
  final LabResult lab;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 16), children: [
              TopBar(title: 'Natija', trailing: CircleBtn(CupertinoIcons.share, tooltip: 'Ulashish', onTap: () => toast(context, 'Ulashish — tez kunda'))),
              const SizedBox(height: 18),
              Text(lab.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.9)),
              const SizedBox(height: 4),
              Text('${lab.date} · ${lab.clinic}', style: TextStyle(fontSize: 14, color: c.muted)),
              const SizedBox(height: 16),
              Section(children: [
                for (final r in lab.rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text('Me’yor: ${r.range}', style: TextStyle(fontSize: 12.5, color: c.muted)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(text: r.value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: r.flag == 0 ? c.text : c.danger)),
                          TextSpan(text: ' ${r.unit}', style: TextStyle(fontSize: 12, color: c.muted)),
                        ])),
                        if (r.flag != 0)
                          Text(r.flag > 0 ? '↑ Yuqori' : '↓ Past', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.danger)),
                      ]),
                    ]),
                  ),
              ]),
              const SizedBox(height: 12),
              Tap(
                radius: 18,
                color: c.surf,
                onTap: () => toast(context, '${lab.fileName} — yuklab olish tez kunda'),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    _IconBox(CupertinoIcons.doc_richtext, bg: c.bg, fg: c.danger, size: 42),
                    const SizedBox(width: 12),
                    Expanded(child: Text(lab.fileName, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
                    Icon(CupertinoIcons.arrow_down_circle, color: c.muted),
                  ]),
                ),
              ),
              if (lab.abnormal > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    Icon(CupertinoIcons.info_circle, color: c.warn),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Natijani shifokoringiz bilan muhokama qiling', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.warn))),
                  ]),
                ),
              ],
            ]),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line))),
            child: PrimaryButton('Shifokorga ko‘rsatish', icon: CupertinoIcons.bandage, onTap: () => push(context, DoctorScreen(doctors[lab.title.contains('Vitamin') ? 3 : 0]))),
          ),
        ]),
      ),
    );
  }
}

// ═══ RETSEPTLAR ═════════════════════════════════════

class PrescriptionsScreen extends StatefulWidget {
  const PrescriptionsScreen({super.key});

  @override
  State<PrescriptionsScreen> createState() => _PrescriptionsScreenState();
}

class _PrescriptionsScreenState extends State<PrescriptionsScreen> {
  int seg = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final list = prescriptions.where((p) => p.active == (seg == 0)).toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 24), children: [
          const TopBar(title: 'Retseptlar'),
          const SizedBox(height: 16),
          Seg(items: const ['Faol', 'Arxiv'], value: seg, onChanged: (v) => setState(() => seg = v)),
          const SizedBox(height: 16),
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Tap(
                radius: 22,
                color: c.surf,
                onTap: () => push(context, PrescriptionDetailScreen(p)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(p.diagnosis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                      Text(p.code, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
                    ]),
                    const SizedBox(height: 4),
                    Text('${doctorById(p.doctorId).name} · ${p.date}', style: TextStyle(fontSize: 13, color: c.muted)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final m in p.meds)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(CupertinoIcons.capsule, size: 15, color: seg == 0 ? kYellow : c.muted),
                            const SizedBox(width: 5),
                            Text('${m.name} ${m.dose}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                    ]),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class PrescriptionDetailScreen extends StatelessWidget {
  const PrescriptionDetailScreen(this.p, {super.key});
  final Prescription p;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = doctorById(p.doctorId);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 24), children: [
          TopBar(title: 'Retsept', trailing: CircleBtn(CupertinoIcons.share, tooltip: 'Ulashish', onTap: () => toast(context, 'Ulashish — tez kunda'))),
          const SizedBox(height: 16),
          // Dorixonada ko'rsatish uchun kod
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Dorixonada ko‘rsating', style: TextStyle(fontSize: 13, color: c.heroMuted)),
                  const SizedBox(height: 4),
                  Text(p.code, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 1, color: kYellow)),
                  const SizedBox(height: 4),
                  Text(p.active ? 'Amal qiladi' : 'Muddati tugagan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.active ? const Color(0xFF7BE0A3) : c.heroMuted)),
                ]),
              ),
              Container(
                width: 92,
                height: 92,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: CustomPaint(painter: QrPainter(p.code)),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Text(p.diagnosis, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.8)),
          const SizedBox(height: 10),
          Row(children: [
            Avatar(d.initials, size: 40, color: d.color),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)), Text('${p.clinic} · ${p.date}', style: TextStyle(fontSize: 12.5, color: c.muted))])),
          ]),
          _sectionLabel(context, 'DORILAR'),
          for (final m in p.meds)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  _IconBox(CupertinoIcons.capsule, bg: c.warnBg, fg: c.warn),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${m.name} · ${m.dose}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(m.schedule, style: TextStyle(fontSize: 13, color: c.muted)),
                    ]),
                  ),
                  Text('${m.days} kun', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          _sectionLabel(context, 'KO‘RSATMA'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
            child: Text(p.instructions, style: const TextStyle(fontSize: 15, height: 1.45)),
          ),
          if (p.active) ...[
            const SizedBox(height: 16),
            Row(children: [
              const Expanded(child: Text('Dori ichishni eslatish', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              _ReminderToggle(),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _ReminderToggle extends StatefulWidget {
  @override
  State<_ReminderToggle> createState() => _ReminderToggleState();
}

class _ReminderToggleState extends State<_ReminderToggle> {
  bool on = true;
  @override
  Widget build(BuildContext context) => Toggle(value: on, onChanged: (v) => setState(() => on = v));
}

/// Kod asosida QR'ga o'xshash naqsh (demo). Haqiqiy QR keyin publicToken'dan chiziladi.
class QrPainter extends CustomPainter {
  QrPainter(this.seed);
  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final cell = size.width / n;
    final p = Paint()..color = kInk;
    var h = seed.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0x7fffffff);
    bool finder(int x, int y) {
      for (final (ox, oy) in [(0, 0), (n - 7, 0), (0, n - 7)]) {
        final dx = x - ox, dy = y - oy;
        if (dx >= 0 && dx < 7 && dy >= 0 && dy < 7) {
          return dx == 0 || dy == 0 || dx == 6 || dy == 6 || (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4);
        }
      }
      return false;
    }

    bool inFinderZone(int x, int y) => (x < 8 && y < 8) || (x >= n - 8 && y < 8) || (x < 8 && y >= n - 8);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        bool on;
        if (inFinderZone(x, y)) {
          on = finder(x, y);
        } else {
          h = (h * 1103515245 + 12345) & 0x7fffffff;
          on = (h >> 16) & 1 == 1;
        }
        if (on) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + .3, cell + .3), p);
      }
    }
  }

  @override
  bool shouldRepaint(QrPainter old) => old.seed != seed;
}

// ═══ KLINIKALAR ═════════════════════════════════════

class ClinicsScreen extends StatefulWidget {
  const ClinicsScreen({super.key});

  @override
  State<ClinicsScreen> createState() => _ClinicsScreenState();
}

class _ClinicsScreenState extends State<ClinicsScreen> {
  String q = '';
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    final list = clinics.where((k) => q.isEmpty || k.name.toLowerCase().contains(q) || k.services.any((s) => s.toLowerCase().contains(q))).toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 24), children: [
          const TopBar(title: 'Klinikalar'),
          const SizedBox(height: 16),
          SearchBox(hint: 'Klinika yoki xizmat', onChanged: (v) => setState(() => q = v.toLowerCase())),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 170,
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _MapPainter(context.c))),
                for (var i = 0; i < clinics.length; i++)
                  Positioned(
                    left: [70.0, 210.0, 280.0][i],
                    top: [80.0, 30.0, 105.0][i],
                    child: GestureDetector(
                      onTap: () => setState(() => selected = i),
                      child: _MapPin(selected: selected == i, plus: clinics[i].plus),
                    ),
                  ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: context.c.bg, borderRadius: BorderRadius.circular(10)),
                    child: Text(clinics[selected].name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < list.length; i++) _ClinicRow(list[i], last: i == list.length - 1),
        ]),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.selected, required this.plus});
  final bool selected, plus;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: selected ? 40 : 30,
        height: selected ? 40 : 30,
        decoration: BoxDecoration(
          color: selected ? kInk : kYellow,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: Icon(CupertinoIcons.plus_square_fill, size: selected ? 18 : 14, color: selected ? kYellow : kInk),
      );
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.c);
  final BC c;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = c.surf);
    final park = Paint()..color = const Color(0x332FB36A);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width * .55, s.height * .55, 90, 60), const Radius.circular(14)), park);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(20, 14, 70, 40), const Radius.circular(12)), park);
    final road = Paint()
      ..color = c.bg
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, s.height * .62), Offset(s.width, s.height * .38), road);
    canvas.drawLine(Offset(s.width * .42, 0), Offset(s.width * .5, s.height), road);
    final small = Paint()
      ..color = c.line
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, s.height * .25), Offset(s.width, s.height * .2), small);
    canvas.drawLine(Offset(s.width * .78, 0), Offset(s.width * .85, s.height), small);
    canvas.drawLine(Offset(s.width * .15, 0), Offset(s.width * .1, s.height), small);
    // "Siz" nuqtasi
    final me = Offset(s.width * .3, s.height * .38);
    canvas.drawCircle(me, 16, Paint()..color = const Color(0x332F7CF6));
    canvas.drawCircle(me, 7, Paint()..color = Colors.white);
    canvas.drawCircle(me, 5, Paint()..color = const Color(0xFF2F7CF6));
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.c != c;
}

class _ClinicRow extends StatelessWidget {
  const _ClinicRow(this.k, {this.last = false});
  final Clinic k;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: () => push(context, ClinicDetailScreen(k)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
        child: Row(children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(18)),
            child: const Center(child: BeesMark(height: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${k.distanceKm} km · ★ ${k.rating}', style: TextStyle(fontSize: 13, color: c.muted)),
              const SizedBox(height: 4),
              Text(k.open ? 'Ochiq · ${k.hours}' : 'Yopiq · ertaga ${k.hours.split(' ').first}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: k.open ? c.live : c.muted)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (k.plus) const PlusBadge() else const SizedBox(height: 24),
            const SizedBox(height: 10),
            Icon(CupertinoIcons.chevron_forward, color: c.muted),
          ]),
        ]),
      ),
    );
  }
}

class ClinicDetailScreen extends StatelessWidget {
  const ClinicDetailScreen(this.k, {super.key});
  final Clinic k;

  Widget _action(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    final c = context.c;
    return Expanded(
      child: Tap(
        radius: 18,
        color: c.surf,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [Icon(icon, size: 22), const SizedBox(height: 4), Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final docs = k.doctorIds.map(doctorById).toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 24), children: [
          const TopBar(),
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(28)),
              child: const Center(child: BeesMark(height: 44)),
            ),
          ),
          const SizedBox(height: 12),
          Text(k.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.7)),
          const SizedBox(height: 3),
          Text(k.address, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.muted)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Flexible(child: Text(k.open ? 'Ochiq · ${k.hours}' : 'Yopiq · ${k.hours}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: k.open ? c.live : c.muted))),
            if (k.plus) ...[const SizedBox(width: 8), const PlusBadge()],
          ]),
          const SizedBox(height: 16),
          Row(children: [
            _action(context, CupertinoIcons.phone, 'Qo‘ng‘iroq', () => toast(context, k.phone)),
            const SizedBox(width: 8),
            _action(context, CupertinoIcons.location_fill, 'Yo‘nalish', () => toast(context, '${k.distanceKm} km · xarita tez kunda')),
            const SizedBox(width: 8),
            _action(context, CupertinoIcons.paperplane, 'Telegram', () => toast(context, 'Telegram — tez kunda')),
          ]),
          _sectionLabel(context, 'XIZMATLAR'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final s in k.services) Chip2(s)]),
          _sectionLabel(context, 'SHIFOKORLAR'),
          liveScope((_) => Column(children: [for (var i = 0; i < docs.length; i++) DoctorRow(docs[i], last: i == docs.length - 1)])),
        ]),
      ),
    );
  }
}

/// Jonli navbat raqamlari o'zgarganda qayta chizadi.
Widget liveScope(Widget Function(BuildContext) b) => ListenableBuilder(listenable: appState, builder: (ctx, _) => b(ctx));
