import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'doctors.dart';
import 'live_catalog.dart' show tr, doctorPhoto;

// ─── Shifokorlar ro'yxati: yangi kartalar (dizayn: "Bees — shifokorlar ro'yxati") ───

void _open(BuildContext context, Doctor d) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DoctorScreen(d)));

String _cleanName(Doctor d) => d.name.replaceFirst('Dr. ', '');

/// Qora fonli kichik "PLUS" belgisi.
class _PlusTag extends StatelessWidget {
  const _PlusTag();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(6)),
        child: const Text('PLUS', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: kYellow, letterSpacing: .2)),
      );
}

/// Sariq fonli reyting: ★ 4.8
class _RatingPill extends StatelessWidget {
  const _RatingPill(this.rating);
  final double rating;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: dark ? const Color(0xFF3A3000) : const Color(0xFFFFF6D6), borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(CupertinoIcons.star_fill, size: 12, color: kYellow),
        const SizedBox(width: 3),
        Text(rating > 0 ? rating.toStringAsFixed(1) : tr('Yangi', 'Новый', 'New'),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: dark ? kYellow : const Color(0xFF6E5200))),
      ]),
    );
  }
}

Widget _cardBox(BC c, {required Widget child, EdgeInsets padding = const EdgeInsets.all(14), double radius = 22}) => DecoratedBox(
      decoration: BoxDecoration(
        color: c.surf,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1))],
      ),
      child: Padding(padding: padding, child: child),
    );

/// Bosh sahifa: ixcham karta — chapda rasm, ism, mutaxassislik, o'ngda reyting.
class DoctorTile extends StatelessWidget {
  const DoctorTile(this.d, {super.key});
  final Doctor d;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final sub = [if (d.spec.isNotEmpty) d.spec, if (d.years > 0) '${d.years} ${tr('yil', 'лет', 'yrs')}'].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tap(
        radius: 20,
        onTap: () => _open(context, d),
        child: _cardBox(
          c,
          radius: 20,
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          child: Row(children: [
            Avatar(d.initials, size: 58, radius: 18, color: d.color, live: d.live, ring: c.surf, photo: doctorPhoto(d.apiData?['photo'])),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(_cleanName(d), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -.3)),
                  ),
                  if (d.plus) ...[const SizedBox(width: 6), const _PlusTag()],
                ]),
                const SizedBox(height: 3),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: c.muted)),
                if (d.live) ...[
                  const SizedBox(height: 3),
                  Text(tr('Hozir №${d.current} · ${d.waiting} kishi kutmoqda', 'Сейчас №${d.current} · ждут ${d.waiting}', 'Now #${d.current} · ${d.waiting} waiting'),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ok)),
                ],
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              _RatingPill(d.rating),
              const SizedBox(height: 8),
              Icon(CupertinoIcons.chevron_forward, size: 16, color: c.faint),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Mutaxassislik nomiga mos belgi.
IconData specialtyIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('kardio') || n.contains('кардио')) return Icons.monitor_heart_outlined;
  if (n.contains('nevro') || n.contains('невро') || n.contains('psix') || n.contains('псих')) return Icons.psychology_outlined;
  if (n.contains('pediat') || n.contains('педиат')) return Icons.child_care_outlined;
  if (n.contains('stomat') || n.contains('стомат') || n.contains('tish')) return Icons.mood_outlined;
  if (n.contains('ginek') || n.contains('гинек')) return Icons.pregnant_woman_outlined;
  if (n.contains('oftal') || n.contains('офтал') || n.contains('ko‘z') || n.contains("ko'z")) return Icons.visibility_outlined;
  if (n.contains('lor') || n.contains('лор') || n.contains('otorin')) return Icons.hearing_outlined;
  if (n.contains('derma') || n.contains('дерма')) return Icons.face_outlined;
  if (n.contains('urol') || n.contains('урол') || n.contains('nefro')) return Icons.water_drop_outlined;
  if (n.contains('terap') || n.contains('терап')) return Icons.medical_services_outlined;
  return Icons.medical_information_outlined;
}

/// "Bugun qabulda" lentasidagi karta: hozirgi raqam va kutayotganlar.
class LiveDoctorCard extends StatelessWidget {
  const LiveDoctorCard(this.d, {super.key});
  final Doctor d;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 164,
      child: Tap(
        radius: 22,
        color: c.surf,
        onTap: () => _open(context, d),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: kLiveGreen, width: 2)),
              child: Avatar(d.initials, size: 44, radius: 14, color: d.color, photo: doctorPhoto(d.apiData?['photo'])),
            ),
            const SizedBox(height: 10),
            Text(_cleanName(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text(d.spec, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(10)),
              child: Text(tr('№${d.current} · ${d.waiting} kutmoqda', '№${d.current} · ждут ${d.waiting}', '#${d.current} · ${d.waiting} waiting'),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.ok)),
            ),
          ]),
        ),
      ),
    );
  }
}

