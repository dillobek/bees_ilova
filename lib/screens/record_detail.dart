import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart' show tr, fmtDay, doctorPhoto;
import 'records.dart';

// ─── Tahlil/hujjat va retsept sahifalari (API ma'lumoti bilan) ───────────

String _loc(Object? v) {
  if (v is Map) return (v['nameUz'] ?? v['name'] ?? '').toString();
  return v?.toString() ?? '';
}

String _person(Object? d) => d is Map ? [d['firstName'], d['lastName']].whereType<String>().join(' ') : '';

Widget _label(BuildContext context, String t) => Padding(
      padding: const EdgeInsets.only(left: 4, top: 22, bottom: 10),
      child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .6, color: context.c.muted)),
    );

/// Hujjat turi: tahlil, xulosa, UZI va h.k.
String docTypeLabel(Object? type) {
  final t = type?.toString().toUpperCase() ?? '';
  if (t.contains('ANAL') || t.contains('LAB') || t.contains('TEST')) return tr('Tahlil', 'Анализ', 'Lab test');
  if (t.contains('CONCL') || t.contains('XULOSA') || t.contains('REPORT')) return tr('Xulosa', 'Заключение', 'Report');
  if (t.contains('UZI') || t.contains('ULTRA') || t.contains('XRAY') || t.contains('MRI') || t.contains('CT')) return tr('Tekshiruv', 'Исследование', 'Imaging');
  return tr('Hujjat', 'Документ', 'Document');
}

/// Hujjat turiga mos ikonka.
IconData docTypeIcon(Object? type) {
  final t = type?.toString().toUpperCase() ?? '';
  if (t.contains('CONCL') || t.contains('XULOSA') || t.contains('REPORT')) return CupertinoIcons.doc_text_fill;
  if (t.contains('UZI') || t.contains('ULTRA') || t.contains('XRAY') || t.contains('MRI') || t.contains('CT')) return CupertinoIcons.waveform_path_ecg;
  return CupertinoIcons.lab_flask_solid;
}

class DocumentScreen extends StatefulWidget {
  const DocumentScreen(this.doc, {super.key});
  final Map<String, dynamic> doc;

  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  Map<String, dynamic> get doc => widget.doc;
  bool opening = false;

  /// Faylni ochishdan oldin serverda borligini tekshiradi — 404 bo'lsa xom xato o'rniga tushunarli xabar.
  Future<void> _open(String url) async {
    if (opening) return;
    setState(() => opening = true);
    final exists = await Api.fileExists(url);
    if (!mounted) return;
    setState(() => opening = false);
    if (exists == null) {
      toast(context, networkErrorMessage);
      return;
    }
    if (!exists) {
      await iosInfo(context,
          title: tr('Fayl topilmadi', 'Файл не найден', 'File not found'),
          message: tr('Klinika bu faylni qayta yuklashi kerak. Klinikaga murojaat qiling.', 'Клинике нужно загрузить файл заново. Обратитесь в клинику.',
              'The clinic needs to upload this file again. Please contact the clinic.'),
          ok: tr('Tushunarli', 'Понятно', 'OK'));
      return;
    }
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) toast(context, tr('Faylni ochib bo‘lmadi', 'Не удалось открыть файл', 'Could not open the file'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final url = Api.mediaUrl(doc['fileUrl']);
    final mime = doc['mimeType']?.toString() ?? '';
    final pdf = mime.contains('pdf');
    final image = mime.startsWith('image/');
    final description = doc['description']?.toString().trim() ?? '';
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
          TopBar(title: docTypeLabel(doc['type'])),
          const SizedBox(height: 14),
          Row(children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(color: const Color(0xFF007AFF).withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
              child: Icon(docTypeIcon(doc['type']), color: const Color(0xFF007AFF), size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((doc['title'] ?? docTypeLabel(doc['type'])).toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.6)),
                const SizedBox(height: 2),
                Text([_loc(doc['clinic']), fmtDay(doc['createdAt'], relative: false)].where((s) => s.isNotEmpty).join(' · '),
                    style: TextStyle(fontSize: 14, color: c.muted)),
              ]),
            ),
          ]),
          if (image && url != null) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
          ],
          if (description.isNotEmpty) ...[
            _label(context, tr('IZOH', 'ОПИСАНИЕ', 'NOTES')),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(18)),
              child: Text(description, style: const TextStyle(fontSize: 15.5, height: 1.45)),
            ),
          ],
          _label(context, tr('FAYL', 'ФАЙЛ', 'FILE')),
          Tap(
            radius: 18,
            color: c.surf,
            onTap: url == null ? null : () => _open(url),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(12)),
                  child: Icon(pdf ? CupertinoIcons.doc_richtext : image ? CupertinoIcons.photo : CupertinoIcons.doc, color: pdf ? c.danger : c.text),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((doc['originalName'] ?? tr('Fayl', 'Файл', 'File')).toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(url == null ? tr('Fayl biriktirilmagan', 'Файл не прикреплён', 'No file attached') : tr('Ochish yoki yuklab olish', 'Открыть или скачать', 'Open or download'),
                        style: TextStyle(fontSize: 13, color: c.muted)),
                  ]),
                ),
                if (opening) const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) else Icon(CupertinoIcons.arrow_down_circle, color: c.muted),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Icon(CupertinoIcons.info_circle, color: c.warn),
              const SizedBox(width: 10),
              Expanded(
                child: Text(tr('Natijani shifokoringiz bilan muhokama qiling', 'Обсудите результат с вашим врачом', 'Discuss the result with your doctor'),
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.warn)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class PrescriptionScreen extends StatelessWidget {
  const PrescriptionScreen(this.rx, {super.key});
  final Map<String, dynamic> rx;

  void _copy(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    toast(context, tr('Kod nusxalandi', 'Код скопирован', 'Code copied'));
  }

  /// Dorixonada skanerlash uchun QR katta ko'rinishda.
  void _bigQr(BuildContext context, String code) => showDialog<void>(
        context: context,
        useRootNavigator: true,
        builder: (ctx) => GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(28),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                QrImageView(data: code, size: 240, backgroundColor: Colors.white, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: kInk),
                    dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: kInk)),
                const SizedBox(height: 14),
                Text(code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: kInk)),
                const SizedBox(height: 4),
                Text(tr('Dorixona xodimiga ko‘rsating', 'Покажите фармацевту', 'Show to the pharmacist'), style: const TextStyle(fontSize: 14, color: Color(0xFF8E8E93))),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final code = (rx['code'] ?? '').toString();
    final meds = (rx['medications'] as List? ?? const []).whereType<Map>().toList();
    final doctor = rx['doctor'];
    final doctorName = _person(doctor);
    final instructions = rx['instructions']?.toString().trim() ?? '';
    final issued = fmtDay(rx['sentAt'] ?? rx['createdAt'], relative: false);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
          TopBar(title: tr('Retsept', 'Рецепт', 'Prescription')),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Dorixonada ko‘rsating', 'Покажите в аптеке', 'Show at the pharmacy'), style: TextStyle(fontSize: 13, color: c.heroMuted)),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(code.isEmpty ? '—' : code, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: .8, color: kYellow)),
                  ),
                  const SizedBox(height: 10),
                  if (code.isNotEmpty)
                    Tap(
                      radius: 12,
                      color: Colors.white.withValues(alpha: .1),
                      onTap: () => _copy(context, code),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(CupertinoIcons.doc_on_doc, size: 14, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(tr('Nusxalash', 'Копировать', 'Copy'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                        ]),
                      ),
                    ),
                ]),
              ),
              if (code.isNotEmpty) ...[
                const SizedBox(width: 14),
                GestureDetector(
                  onTap: () => _bigQr(context, code),
                  child: Container(
                    width: 96,
                    height: 96,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Semantics(
                      label: tr('QR kodni kattalashtirish', 'Увеличить QR-код', 'Enlarge QR code'),
                      button: true,
                      child: QrImageView(data: code, padding: EdgeInsets.zero, backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: kInk),
                          dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: kInk)),
                    ),
                  ),
                ),
              ],
            ]),
          ),
          if (code.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(tr('QR kodni bossangiz kattalashadi', 'Нажмите на QR, чтобы увеличить', 'Tap the QR to enlarge'), style: TextStyle(fontSize: 12.5, color: c.muted)),
            ),
          const SizedBox(height: 18),
          Text(tr('Tashxis', 'Диагноз', 'Diagnosis'), style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 2),
          Text((rx['diagnosis'] ?? '—').toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.8)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Avatar(doctorName.isEmpty ? 'Dr' : doctorName.split(' ').map((s) => s.isEmpty ? '' : s[0]).take(2).join(), size: 42,
                  photo: doctor is Map ? doctorPhoto(doctor['photo']) : null),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(doctorName.isEmpty ? tr('Shifokor', 'Врач', 'Doctor') : doctorName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text([_loc(doctor is Map ? doctor['specialty'] : null), _loc(rx['clinic'])].where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 2, style: TextStyle(fontSize: 12.5, color: c.muted)),
                ]),
              ),
              if (issued.isNotEmpty)
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(tr('Berilgan', 'Выдан', 'Issued'), style: TextStyle(fontSize: 11.5, color: c.muted)),
                  Text(issued, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                ]),
            ]),
          ),
          _label(context, tr('DORILAR', 'ПРЕПАРАТЫ', 'MEDICATIONS') + (meds.isEmpty ? '' : ' · ${meds.length}')),
          for (final m in meds)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(13)),
                      child: Transform.rotate(angle: -.75, child: Icon(CupertinoIcons.capsule_fill, color: c.warn, size: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text((m['name'] ?? '').toString(), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, letterSpacing: -.3))),
                  ]),
                  for (final (label, key) in [
                    (tr('Doza', 'Дозировка', 'Dose'), 'dosage'),
                    (tr('Qabul qilish', 'Приём', 'How to take'), 'frequency'),
                    (tr('Davomiyligi', 'Длительность', 'Duration'), 'duration'),
                  ])
                    if ((m[key] ?? '').toString().trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 52),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(width: 104, child: Text(label, style: TextStyle(fontSize: 13.5, color: c.muted))),
                          Expanded(child: Text(m[key].toString().trim(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                        ]),
                      ),
                ]),
              ),
            ),
          if (instructions.isNotEmpty) ...[
            _label(context, tr('SHIFOKOR KO‘RSATMASI', 'РЕКОМЕНДАЦИИ ВРАЧА', 'DOCTOR’S INSTRUCTIONS')),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
              child: Text(instructions, style: const TextStyle(fontSize: 15, height: 1.45)),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Icon(CupertinoIcons.info_circle, color: c.warn),
              const SizedBox(width: 10),
              Expanded(
                child: Text(tr('Dorilarni shifokor ko‘rsatmasiga qat’iy amal qilib qabul qiling', 'Принимайте препараты строго по назначению врача', 'Take medications exactly as prescribed'),
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.warn)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Bo'sh ro'yxatda: sahifa qanday ko'rinishini namuna bilan ko'rsatish.
class SamplePreviewCard extends StatelessWidget {
  const SamplePreviewCard({super.key, required this.prescription});
  final bool prescription;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tap(
      radius: 18,
      color: c.surf,
      onTap: () => push(context, prescription ? PrescriptionDetailScreen(prescriptions.first) : LabDetailScreen(labs.firstWhere((l) => l.ready))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: kYellow.withValues(alpha: .18), borderRadius: BorderRadius.circular(12)),
            child: const Icon(CupertinoIcons.eye_fill, color: Color(0xFFB38600), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Namunani ko‘rish', 'Посмотреть пример', 'See an example'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(
                prescription
                    ? tr('Shifokor retsept yozganda shunday ko‘rinadi', 'Так выглядит рецепт от врача', 'How a prescription from your doctor looks')
                    : tr('Klinika natija yuklaganda shunday ko‘rinadi', 'Так выглядит результат из клиники', 'How a result from the clinic looks'),
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
            ]),
          ),
          Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
        ]),
      ),
    );
  }
}
