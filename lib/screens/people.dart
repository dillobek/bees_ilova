import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart' show tr, fmtDay, StatusPill;

// ─── Profil va farzandlar: tahrirlash formalari va farzand sahifasi ─────────
// API: PATCH /users/:id/profile, GET/POST /users/:id/children(-medical),
//      PATCH|DELETE /users/:id/children/:childId

/// "1995-04-12T00:00:00Z" → "12.04.1995"
String isoToDots(Object? iso) {
  final d = DateTime.tryParse(iso?.toString().split('T').first ?? '');
  if (d == null) return '';
  return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}

/// "12.04.1995" → "1995-04-12" (noto'g'ri bo'lsa null).
String? dotsToIso(String s) {
  final m = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$').firstMatch(s.trim());
  if (m == null) return null;
  final d = int.parse(m[1]!), mo = int.parse(m[2]!), y = int.parse(m[3]!);
  final date = DateTime.utc(y, mo, d);
  if (date.day != d || date.month != mo || y < 1900 || date.isAfter(DateTime.now())) return null;
  return '${m[3]}-${m[2]}-${m[1]}';
}

/// Yoshi: "7 yosh" yoki "8 oylik".
String ageLabel(Object? iso) {
  final b = DateTime.tryParse(iso?.toString().split('T').first ?? '');
  if (b == null) return '';
  final now = DateTime.now();
  var years = now.year - b.year;
  if (now.month < b.month || (now.month == b.month && now.day < b.day)) years--;
  if (years >= 1) return tr('$years yosh', '$years лет', '$years y.o.');
  final months = (now.year - b.year) * 12 + now.month - b.month - (now.day < b.day ? 1 : 0);
  return tr('${months.clamp(0, 11)} oylik', '${months.clamp(0, 11)} мес.', '${months.clamp(0, 11)} mo.');
}

class _DateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final digits = d.length > 8 ? d.substring(0, 8) : d;
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 4) b.write('.');
      b.write(digits[i]);
    }
    final text = b.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Bitta forma maydoni.
class _Field {
  _Field(this.key, this.label, {String initial = '', this.hint = '', this.kind = _Kind.name, this.required = false}) : ctrl = TextEditingController(text: initial);
  final String key, label, hint;
  final _Kind kind;
  final bool required;
  final TextEditingController ctrl;
}

enum _Kind { name, date, pnfl }

/// Ism/familiya/sana/JSHSHIR formasi (pastdan chiquvchi oyna). Saqlansa — API javobi qaytadi.
class _PersonSheet extends StatefulWidget {
  const _PersonSheet({required this.title, required this.fields, required this.onSave, this.gender});
  final String title;
  final List<_Field> fields;
  final String? gender;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> body) onSave;

  @override
  State<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<_PersonSheet> {
  late String? gender = widget.gender;
  bool saving = false;
  String? error;

  static final _name = RegExp(r"^[\p{L}][\p{L}'‘’ʻʼ`\- ]{1,59}$", unicode: true);

  @override
  void dispose() {
    for (final f in widget.fields) {
      f.ctrl.dispose();
    }
    super.dispose();
  }

  String? _validate() {
    for (final f in widget.fields) {
      final v = f.ctrl.text.trim();
      if (v.isEmpty) {
        if (f.required) return tr('${f.label}ni kiriting', 'Заполните: ${f.label}', 'Enter ${f.label}');
        continue;
      }
      switch (f.kind) {
        case _Kind.name when !_name.hasMatch(v):
          return tr('${f.label} noto‘g‘ri', 'Неверно: ${f.label}', 'Invalid ${f.label}');
        case _Kind.date when dotsToIso(v) == null:
          return tr('Sana KK.OO.YYYY ko‘rinishida bo‘lsin', 'Дата в формате ДД.ММ.ГГГГ', 'Date must be DD.MM.YYYY');
        case _Kind.pnfl when !RegExp(r'^\d{14}$').hasMatch(v):
          return tr('JSHSHIR 14 ta raqam', 'ПИНФЛ — 14 цифр', 'PINFL is 14 digits');
        default:
      }
    }
    return null;
  }

  Future<void> _save() async {
    final problem = _validate();
    if (problem != null) return setState(() => error = problem);
    final body = <String, dynamic>{
      for (final f in widget.fields)
        f.key: switch (f.kind) {
          _Kind.date => f.ctrl.text.trim().isEmpty ? '' : dotsToIso(f.ctrl.text)!,
          _ => f.ctrl.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        },
      if (gender != null) 'gender': gender,
    };
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final res = await widget.onSave(body);
      if (mounted) Navigator.pop(context, res);
    } catch (e) {
      if (mounted) setState(() => error = e is ApiException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5)),
          const SizedBox(height: 16),
          for (final f in widget.fields) ...[
            Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(f.label, style: TextStyle(fontSize: 13, color: c.muted))),
            CupertinoTextField(
              key: ValueKey(f.key),
              controller: f.ctrl,
              placeholder: f.hint,
              keyboardType: f.kind == _Kind.name ? TextInputType.name : TextInputType.number,
              textCapitalization: f.kind == _Kind.name ? TextCapitalization.words : TextCapitalization.none,
              inputFormatters: switch (f.kind) {
                _Kind.date => [_DateFormatter()],
                _Kind.pnfl => [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(14)],
                _Kind.name => [LengthLimitingTextInputFormatter(60)],
              },
              onChanged: (_) => setState(() => error = null),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              style: TextStyle(fontSize: 17, color: c.text),
              decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(12)),
            ),
            const SizedBox(height: 12),
          ],
          if (widget.gender != null || gender != null) ...[
            Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(tr('Jins', 'Пол', 'Gender'), style: TextStyle(fontSize: 13, color: c.muted))),
            Seg(
              items: [tr('Erkak', 'Мужской', 'Male'), tr('Ayol', 'Женский', 'Female')],
              value: gender == 'FEMALE' ? 1 : 0,
              onChanged: (v) => setState(() => gender = v == 1 ? 'FEMALE' : 'MALE'),
            ),
            const SizedBox(height: 12),
          ],
          if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: const TextStyle(fontSize: 14, color: Color(0xFFFF3B30)))),
          const SizedBox(height: 4),
          PrimaryButton(tr('Saqlash', 'Сохранить', 'Save'), gold: true, loading: saving, onTap: _save),
        ]),
      ),
    );
  }
}

Future<Map<String, dynamic>?> _sheet(BuildContext context, Widget child) => showModalBottomSheet<Map<String, dynamic>>(context: context, useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => child,
    );

/// Demo rejimdagi farzandlar (API'siz).
final demoChildren = <Map<String, dynamic>>[];

String get _uid => Uri.encodeComponent(appState.userId ?? '');

// ─── Profil ─────────────────────────────────────────

/// Profilni tahrirlash. Saqlansa true.
Future<bool> openProfileEditor(BuildContext context) async {
  var user = <String, dynamic>{'firstName': appState.firstName, 'lastName': appState.lastName};
  if (apiEnabled && appState.userId != null) {
    try {
      user = await api.getMap('/users/$_uid', token: appState.accessToken);
    } catch (_) {/* forma joriy ism bilan ochiladi */}
  }
  if (!context.mounted) return false;
  final saved = await _sheet(
    context,
    _PersonSheet(
      title: tr('Profilni tahrirlash', 'Редактировать профиль', 'Edit profile'),
      gender: user['gender']?.toString() == 'FEMALE' ? 'FEMALE' : 'MALE',
      fields: [
        _Field('firstName', tr('Ism', 'Имя', 'First name'), initial: user['firstName']?.toString() ?? '', required: true),
        _Field('lastName', tr('Familiya', 'Фамилия', 'Last name'), initial: user['lastName']?.toString() ?? '', required: true),
        _Field('birthDate', tr('Tug‘ilgan sana', 'Дата рождения', 'Date of birth'), initial: isoToDots(user['birthDate']), hint: 'KK.OO.YYYY', kind: _Kind.date),
      ],
      onSave: (body) async {
        if ((body['birthDate'] as String).isEmpty) body.remove('birthDate');
        if (!apiEnabled) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return body;
        }
        final res = await api.patch('/users/$_uid/profile', token: appState.accessToken, body: body);
        return (res as Map).cast<String, dynamic>();
      },
    ),
  );
  if (saved == null) return false;
  appState.set(() {
    appState.firstName = saved['firstName']?.toString() ?? appState.firstName;
    appState.lastName = saved['lastName']?.toString() ?? appState.lastName;
  });
  await appState.saveSession();
  if (context.mounted) toast(context, tr('Profil saqlandi', 'Профиль сохранён', 'Profile saved'));
  return true;
}

// ─── Farzandlar ─────────────────────────────────────

List<_Field> _childFields([Map<String, dynamic>? c]) => [
      _Field('firstName', tr('Ism', 'Имя', 'First name'), initial: c?['firstName']?.toString() ?? '', required: true),
      _Field('lastName', tr('Familiya', 'Фамилия', 'Last name'), initial: c?['lastName']?.toString() ?? '', required: true),
      _Field('fatherName', tr('Otasining ismi', 'Отчество', 'Father’s name'), initial: c?['fatherName']?.toString() ?? ''),
      _Field('birthDate', tr('Tug‘ilgan sana', 'Дата рождения', 'Date of birth'), initial: isoToDots(c?['birthDate']), hint: 'KK.OO.YYYY', kind: _Kind.date),
      _Field('pnfl', tr('JSHSHIR (ixtiyoriy)', 'ПИНФЛ (необязательно)', 'PINFL (optional)'), initial: c?['pnfl']?.toString() ?? '', hint: '14 ta raqam', kind: _Kind.pnfl),
    ];

/// Farzand qo'shish. Qo'shilsa — yangi farzand.
Future<Map<String, dynamic>?> openAddChild(BuildContext context) => _sheet(
      context,
      _PersonSheet(
        title: tr('Farzand qo‘shish', 'Добавить ребёнка', 'Add a child'),
        fields: _childFields(),
        onSave: (body) async {
          body.removeWhere((_, v) => v == '');
          if (!apiEnabled) {
            final kid = {'id': 'demo-${DateTime.now().millisecondsSinceEpoch}', ...body};
            demoChildren.add(kid);
            return kid;
          }
          return api.post('/users/$_uid/children', body, token: appState.accessToken);
        },
      ),
    );

/// Farzand sahifasi: ma'lumotlari, yoshi, qabullari; tahrirlash va o'chirish.
class ChildScreen extends StatefulWidget {
  const ChildScreen(this.child, {super.key});
  final Map<String, dynamic> child;

  @override
  State<ChildScreen> createState() => _ChildScreenState();
}

class _ChildScreenState extends State<ChildScreen> {
  late Map<String, dynamic> child = widget.child;
  bool changed = false;
  late Future<List<Map<String, dynamic>>> visits = _visits();

  String get name => [child['firstName'], child['lastName']].whereType<String>().where((s) => s.isNotEmpty).join(' ');

  /// Farzand uchun olingan navbatlar (bemor ismi farzand ismiga mos keladi).
  Future<List<Map<String, dynamic>>> _visits() async {
    if (!apiEnabled || appState.userId == null) return const [];
    final all = await api.list('/users/$_uid/appointments', token: appState.accessToken);
    String norm(Object? s) => (s?.toString() ?? '').toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    final me = norm(name);
    return all.where((a) => norm(a['patientName']) == me || (a['childId'] != null && a['childId'] == child['id'])).toList()
      ..sort((a, b) => b['date'].toString().compareTo(a['date'].toString()));
  }

  Future<void> _edit() async {
    final res = await _sheet(
      context,
      _PersonSheet(
        title: tr('Ma’lumotni tahrirlash', 'Редактировать', 'Edit details'),
        fields: _childFields(child),
        onSave: (body) async {
          if (!apiEnabled) {
            final kid = {...child, ...body};
            demoChildren[demoChildren.indexWhere((k) => k['id'] == child['id'])] = kid;
            return kid;
          }
          final r = await api.patch('/users/$_uid/children/${Uri.encodeComponent(child['id'].toString())}', token: appState.accessToken, body: body);
          return (r as Map).cast<String, dynamic>();
        },
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      child = res;
      changed = true;
      visits = _visits();
    });
    toast(context, tr('Saqlandi', 'Сохранено', 'Saved'));
  }

  Future<void> _remove() async {
    final ok = await iosConfirm(context,
        title: tr('$name o‘chirilsinmi?', 'Удалить: $name?', 'Remove $name?'),
        message: tr('Farzand ro‘yxatdan olib tashlanadi. Qabullar tarixi saqlanib qoladi.', 'Ребёнок будет удалён из списка. История приёмов сохранится.', 'The child is removed from your list. Visit history is kept.'),
        confirm: tr('O‘chirish', 'Удалить', 'Remove'),
        cancel: tr('Bekor', 'Отмена', 'Cancel'),
        destructive: true);
    if (!ok || !mounted) return;
    try {
      if (!apiEnabled) demoChildren.removeWhere((k) => k['id'] == child['id']);
      if (apiEnabled) await api.delete('/users/$_uid/children/${Uri.encodeComponent(child['id'].toString())}', token: appState.accessToken);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, e is ApiException ? e.message : e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final initials = name.split(' ').where((s) => s.isNotEmpty).take(2).map((s) => s[0].toUpperCase()).join();
    final pnfl = child['pnfl']?.toString() ?? '';
    final age = ageLabel(child['birthDate']);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, changed);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
            TopBar(
              title: '',
              trailing: CircleBtn(CupertinoIcons.pencil, tooltip: tr('Tahrirlash', 'Редактировать', 'Edit'), onTap: _edit),
            ),
            const SizedBox(height: 8),
            Center(child: Avatar(initials.isEmpty ? '?' : initials, size: 84, color: const Color(0xFFFFB340))),
            const SizedBox(height: 12),
            Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.7)),
            if (age.isNotEmpty) Text(age, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: c.muted)),
            const SizedBox(height: 22),
            Section(children: [
              _info(c, tr('Ism', 'Имя', 'First name'), child['firstName']),
              _info(c, tr('Familiya', 'Фамилия', 'Last name'), child['lastName']),
              _info(c, tr('Otasining ismi', 'Отчество', 'Father’s name'), child['fatherName']),
              _info(c, tr('Tug‘ilgan sana', 'Дата рождения', 'Date of birth'), isoToDots(child['birthDate'])),
              _info(c, tr('JSHSHIR', 'ПИНФЛ', 'PINFL'), pnfl.length == 14 ? '${pnfl.substring(0, 4)} •••• ${pnfl.substring(10)}' : ''),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(tr('QABULLARI', 'ПРИЁМЫ', 'VISITS'), style: TextStyle(fontSize: 12.5, color: c.muted, letterSpacing: .2)),
            ),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: visits,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: IosLoader());
                final items = snap.data ?? const [];
                if (items.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(14)),
                    child: Column(children: [
                      Icon(CupertinoIcons.calendar, size: 30, color: c.faint),
                      const SizedBox(height: 8),
                      Text(tr('Hali qabul yo‘q', 'Приёмов пока нет', 'No visits yet'), style: TextStyle(fontSize: 15, color: c.muted)),
                      const SizedBox(height: 4),
                      Text(tr('Navbat olishda “Kim uchun” → farzandni tanlang', 'При записи выберите ребёнка', 'Pick the child when booking'),
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: c.faint)),
                    ]),
                  );
                }
                return Section(children: [
                  for (final a in items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text([a['doctor']?['firstName'], a['doctor']?['lastName']].whereType<String>().join(' '),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            Text('${fmtDay(a['date'])} · ${a['startTime'] ?? ''}', style: TextStyle(fontSize: 13.5, color: c.muted)),
                          ]),
                        ),
                        StatusPill(a['status']),
                      ]),
                    ),
                ]);
              },
            ),
            const SizedBox(height: 28),
            Tap(
              radius: 14,
              color: c.surf,
              onTap: _remove,
              child: SizedBox(height: 50, child: Center(child: Text(tr('Farzandni o‘chirish', 'Удалить ребёнка', 'Remove child'), style: TextStyle(fontSize: 16.5, color: c.danger)))),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _info(BC c, String label, Object? value) {
    final v = value?.toString().trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(children: [
        Text(label, style: const TextStyle(fontSize: 16, letterSpacing: -.3)),
        const SizedBox(width: 12),
        Expanded(child: Text(v.isEmpty ? '—' : v, textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, color: v.isEmpty ? c.faint : c.muted))),
      ]),
    );
  }
}
