import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart';

/// Shifokor reytingi: o'rtacha baho, yulduzlar taqsimoti va izohlar (API: GET /doctors/:id/reviews).
class ReviewSummary {
  ReviewSummary(this.json);
  final Map<String, dynamic> json;

  double get average => (json['average'] as num?)?.toDouble() ?? 0;
  int get count => (json['count'] as num?)?.toInt() ?? 0;
  int share(int stars) => ((json['distribution'] as Map?)?['$stars'] as num?)?.toInt() ?? 0;
  List<Map<String, dynamic>> get items => ((json['items'] as List?) ?? const []).cast<Map>().map((m) => m.cast<String, dynamic>()).toList();
}

Future<ReviewSummary> loadReviews(String doctorId, {double demoRating = 4.8}) async {
  if (!apiEnabled) {
    return ReviewSummary({
      'average': demoRating,
      'count': 3,
      'distribution': {'5': 2, '4': 1, '3': 0, '2': 0, '1': 0},
      'items': [
        {'id': 'r1', 'rating': 5, 'comment': 'Juda e’tiborli shifokor, hammasini tushuntirib berdi.', 'author': 'Dilnoza A.', 'createdAt': DateTime.now().subtract(const Duration(days: 2)).toIso8601String()},
        {'id': 'r2', 'rating': 5, 'comment': 'Navbat tez o‘tdi, rahmat!', 'author': 'Javlon T.', 'createdAt': DateTime.now().subtract(const Duration(days: 9)).toIso8601String()},
        {'id': 'r3', 'rating': 4, 'comment': null, 'author': 'Malika R.', 'createdAt': DateTime.now().subtract(const Duration(days: 20)).toIso8601String()},
      ],
    });
  }
  return ReviewSummary(await api.getMap('/doctors/${Uri.encodeComponent(doctorId)}/reviews'));
}

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 14});
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(value >= i - .25 ? CupertinoIcons.star_fill : value >= i - .75 ? CupertinoIcons.star_lefthalf_fill : CupertinoIcons.star,
              size: size, color: const Color(0xFFFF9F0A)),
      ]);
}

// ─── Shifokor sahifasidagi blok ─────────────────────

class DoctorReviewsSection extends StatefulWidget {
  const DoctorReviewsSection({super.key, required this.doctorId, required this.doctorName, this.demoRating = 4.8});
  final String doctorId, doctorName;
  final double demoRating;

  @override
  State<DoctorReviewsSection> createState() => _DoctorReviewsSectionState();
}

class _DoctorReviewsSectionState extends State<DoctorReviewsSection> {
  late Future<ReviewSummary> data = loadReviews(widget.doctorId, demoRating: widget.demoRating);
  // Reyting bilan birga darhol so'raladi (kechikmasin).
  late Future<Map<String, dynamic>> mine = loadMyReview(widget.doctorId);

  @override
  void initState() {
    super.initState();
    mine;
  }

  void _reload() => setState(() {
        data = loadReviews(widget.doctorId, demoRating: widget.demoRating);
        mine = loadMyReview(widget.doctorId);
      });

  Future<void> _rate([int initial = 0]) async {
    final saved = await openReviewSheet(context, doctorId: widget.doctorId, doctorName: widget.doctorName, initialRating: initial);
    if (saved) _reload();
  }

  /// Baho berish bloki: qabulda bo'lgan — yulduzlar; baho bergan — o'z bahosi; bo'lmagan — tushuntirish.
  Widget _rateBlock(BC c) => FutureBuilder<Map<String, dynamic>>(
        future: mine,
        builder: (context, snap) {
          final e = snap.data;
          if (e == null) return const SizedBox(height: 8);
          final review = (e['review'] as Map?)?.cast<String, dynamic>();
          if (review != null) {
            final r = (review['rating'] as num?)?.toDouble() ?? 0;
            return Row(children: [
              Text(tr('Sizning bahoingiz', 'Ваша оценка', 'Your rating'), style: TextStyle(fontSize: 14.5, color: c.muted)),
              const SizedBox(width: 8),
              Stars(r, size: 15),
              const Spacer(),
              GestureDetector(
                onTap: () => _rate(r.round()),
                child: Text(tr('O‘zgartirish', 'Изменить', 'Edit'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Color(0xFF8A6400))),
              ),
            ]);
          }
          if (e['canReview'] == true) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Qabul qanday o‘tdi? Baho bering', 'Как прошёл приём? Оцените', 'How was your visit? Rate it'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(children: [
                for (var i = 1; i <= 5; i++)
                  GestureDetector(
                    onTap: () => _rate(i),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(CupertinoIcons.star, size: 34, color: const Color(0xFFFF9F0A), semanticLabel: tr('$i yulduz', '$i звезды', '$i stars')),
                    ),
                  ),
              ]),
            ]);
          }
          return Row(children: [
            Icon(CupertinoIcons.info_circle, size: 18, color: c.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(tr('Shifokor qabulida bo‘lganingizdan keyin baho bera olasiz', 'Оценить врача можно после приёма', 'You can rate the doctor after your visit'),
                  style: TextStyle(fontSize: 13.5, color: c.muted)),
            ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return FutureBuilder<ReviewSummary>(
      future: data,
      builder: (context, snap) {
        final r = snap.data;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 20),
          GroupLabel(tr('Reyting va izohlar', 'Рейтинг и отзывы', 'Ratings & reviews'),
              action: (r?.count ?? 0) > 2 ? tr('Barchasi', 'Все', 'See all') : null,
              onAction: r == null ? null : () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => _ReviewsScreen(name: widget.doctorName, summary: r)))),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(14)),
            child: snap.hasError
                ? Text(tr('Izohlar yuklanmadi', 'Отзывы не загрузились', 'Could not load reviews'), style: TextStyle(color: c.muted))
                : r == null
                    ? const IosLoader()
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _Summary(r),
                        for (final item in r.items.take(2)) ...[
                          Divider(height: 22, color: c.line),
                          ReviewTile(item),
                        ],
                        Divider(height: 24, color: c.line),
                        _rateBlock(c),
                      ]),
          ),
        ]);
      },
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.r);
  final ReviewSummary r;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final max = [for (var s = 1; s <= 5; s++) r.share(s)].fold<int>(1, (a, b) => b > a ? b : a);
    return Row(children: [
      Column(children: [
        Text(r.count == 0 ? '—' : r.average.toStringAsFixed(1), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1.2, height: 1)),
        const SizedBox(height: 6),
        Stars(r.average, size: 13),
        const SizedBox(height: 4),
        Text(tr('${r.count} ta baho', '${r.count} оценок', '${r.count} ratings'), style: TextStyle(fontSize: 12.5, color: c.muted)),
      ]),
      const SizedBox(width: 18),
      Expanded(
        child: Column(children: [
          for (var s = 5; s >= 1; s--)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(children: [
                SizedBox(width: 12, child: Text('$s', style: TextStyle(fontSize: 11.5, color: c.muted))),
                const SizedBox(width: 4),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(value: r.share(s) / max, minHeight: 5, backgroundColor: c.fill, color: const Color(0xFFFF9F0A)),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile(this.item, {super.key});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final comment = item['comment']?.toString() ?? '';
    final date = DateTime.tryParse(item['createdAt']?.toString() ?? '');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Flexible(child: Text(item['author']?.toString() ?? tr('Bemor', 'Пациент', 'Patient'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
        const SizedBox(width: 8),
        Stars(((item['rating'] as num?) ?? 0).toDouble(), size: 12),
        const Spacer(),
        if (date != null) Text(fmtDay(date.toIso8601String().substring(0, 10), relative: true), maxLines: 1, style: TextStyle(fontSize: 12.5, color: c.muted)),
      ]),
      if (comment.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(comment, style: TextStyle(fontSize: 14.5, height: 1.35, color: c.text)),
      ],
    ]);
  }
}

class _ReviewsScreen extends StatelessWidget {
  const _ReviewsScreen({required this.name, required this.summary});
  final String name;
  final ReviewSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            TopBar(title: tr('Izohlar', 'Отзывы', 'Reviews')),
            const SizedBox(height: 8),
            Text(name, style: TextStyle(fontSize: 14, color: c.muted)),
            const SizedBox(height: 10),
            Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(14)), child: _Summary(summary)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                for (var i = 0; i < summary.items.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.line),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: ReviewTile(summary.items[i])),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Fikr yozish oynasi ─────────────────────────────

/// Baho va izoh yozish. Server faqat qabulda bo'lgan bemordan qabul qiladi. Saqlansa true qaytadi.
/// Bemor bu shifokorga baho bera oladimi va avvalgi bahosi (demo: har doim mumkin).
Future<Map<String, dynamic>> loadMyReview(String doctorId) async {
  if (!apiEnabled) return {'canReview': true};
  final id = appState.userId, token = appState.accessToken;
  if (id == null || token == null) return {'canReview': false};
  try {
    return await api.getMap('/users/${Uri.encodeComponent(id)}/reviews/${Uri.encodeComponent(doctorId)}', token: token);
  } catch (_) {
    return {'canReview': false};
  }
}

Future<bool> openReviewSheet(BuildContext context, {required String doctorId, required String doctorName, int initialRating = 0}) async {
  Map<String, dynamic>? existing;
  if (apiEnabled) {
    final id = appState.userId, token = appState.accessToken;
    if (id == null || token == null) return false;
    try {
      final e = await api.getMap('/users/${Uri.encodeComponent(id)}/reviews/${Uri.encodeComponent(doctorId)}', token: token);
      if (e['canReview'] != true) {
        if (context.mounted) {
          await iosInfo(context,
              title: tr('Hali fikr qoldira olmaysiz', 'Пока нельзя оставить отзыв', 'You can’t review yet'),
              message: tr('Fikr shifokor qabulida bo‘lganingizdan keyin qoldiriladi', 'Отзыв можно оставить после приёма у врача', 'Reviews open after your visit with this doctor'),
              ok: tr('Tushunarli', 'Понятно', 'OK'));
        }
        return false;
      }
      existing = (e['review'] as Map?)?.cast<String, dynamic>();
    } catch (err) {
      if (context.mounted) toast(context, err.toString());
      return false;
    }
  }
  if (!context.mounted) return false;
  final saved = await showModalBottomSheet<bool>(context: context, useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReviewSheet(doctorId: doctorId, doctorName: doctorName, existing: existing, initialRating: initialRating),
  );
  return saved == true;
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.doctorId, required this.doctorName, this.existing, this.initialRating = 0});
  final String doctorId, doctorName;
  final Map<String, dynamic>? existing;
  final int initialRating;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late int rating = widget.initialRating > 0 ? widget.initialRating : (widget.existing?['rating'] as num?)?.toInt() ?? 0;
  late final comment = TextEditingController(text: widget.existing?['comment']?.toString() ?? '');
  bool saving = false;

  static String _label(int r) => switch (r) {
        1 => tr('Yomon', 'Плохо', 'Poor'),
        2 => tr('Qoniqarsiz', 'Так себе', 'Fair'),
        3 => tr('Yaxshi', 'Хорошо', 'Good'),
        4 => tr('Juda yaxshi', 'Очень хорошо', 'Very good'),
        5 => tr('A’lo', 'Отлично', 'Excellent'),
        _ => tr('Baho bering', 'Поставьте оценку', 'Tap to rate'),
      };

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (rating == 0 || saving) return;
    setState(() => saving = true);
    try {
      if (apiEnabled) {
        await api.post('/users/${Uri.encodeComponent(appState.userId!)}/reviews', {
          'doctorId': widget.doctorId,
          'rating': rating,
          if (comment.text.trim().isNotEmpty) 'comment': comment.text.trim(),
        }, token: appState.accessToken);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      if (!mounted) return;
      toast(context, tr('Rahmat! Fikringiz saqlandi', 'Спасибо! Отзыв сохранён', 'Thanks! Review saved'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(widget.doctorName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.4)),
        const SizedBox(height: 4),
        Text(_label(rating), style: TextStyle(fontSize: 14.5, color: c.muted)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 5; i++)
            Tap(
              radius: 22,
              onTap: () => setState(() => rating = i),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: AnimatedScale(
                  scale: rating >= i ? 1.12 : 1,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(rating >= i ? CupertinoIcons.star_fill : CupertinoIcons.star, size: 38, color: const Color(0xFFFF9F0A)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        CupertinoTextField(
          controller: comment,
          placeholder: tr('Izoh yozing (ixtiyoriy)', 'Напишите отзыв (необязательно)', 'Write a comment (optional)'),
          minLines: 3,
          maxLines: 5,
          maxLength: 1000,
          padding: const EdgeInsets.all(14),
          style: TextStyle(fontSize: 16, color: c.text),
          decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(12)),
        ),
        const SizedBox(height: 16),
        PrimaryButton(tr('Yuborish', 'Отправить', 'Submit'), gold: rating > 0, loading: saving, onTap: rating == 0 ? null : _save),
      ]),
    );
  }
}
