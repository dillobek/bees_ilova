import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'app_state.dart';
import 'api.dart';
import 'screens/auth.dart';
import 'screens/shell.dart';
import 'queue_watch.dart';
import 'theme.dart';
import 'widgets.dart' show appBack;

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  appBack = () => appState.tr('Orqaga', 'Назад', 'Back');
  final signedIn = await appState.restoreSession();
  api.onUnauthorized = () {
    if (appState.accessToken == null) return;
    appState.signOut();
    navigatorKey.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
  };
  queueWatch.onNotify = showTopBanner;
  await queueWatch.restore();
  runApp(BeesApp(signedIn: signedIn));
}

class BeesApp extends StatelessWidget {
  const BeesApp({super.key, this.signedIn = false});
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        title: "Bee's Medical",
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        themeMode: appState.themeMode,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        builder: (context, child) => PhoneFrame(child: child!),
        home: signedIn ? const HomeShell() : const WelcomeScreen(),
      ),
    );
  }
}

OverlayEntry? _banner;

/// iOS uslubidagi bildirishnoma: tepadan tushadi, 5 soniyadan keyin yoki bosilganda yopiladi.
void showTopBanner(String title, String body) {
  final overlay = navigatorKey.currentState?.overlay;
  if (overlay == null) return;
  _banner?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (context) => _TopBanner(title: title, body: body, onDone: () {
        if (_banner == entry) _banner = null;
        if (entry.mounted) entry.remove();
      }));
  _banner = entry;
  overlay.insert(entry);
}

class _TopBanner extends StatefulWidget {
  const _TopBanner({required this.title, required this.body, required this.onDone});
  final String title, body;
  final VoidCallback onDone;

  @override
  State<_TopBanner> createState() => _TopBannerState();
}

class _TopBannerState extends State<_TopBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5), _close);
  }

  Future<void> _close() async {
    if (!mounted) return;
    await _ctrl.reverse();
    widget.onDone();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Positioned(
      left: 10,
      right: 10,
      top: MediaQuery.of(context).padding.top + 6,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -1.4), end: Offset.zero).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic)),
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: _close,
            onVerticalDragEnd: (_) => _close(),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surf.withValues(alpha: .97),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8))],
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(9)),
                  child: const Icon(CupertinoIcons.bell_fill, size: 20, color: kInk),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text("BEE'S MEDICAL", style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.muted, letterSpacing: .3)),
                      const Spacer(),
                      Text(appState.tr('hozir', 'сейчас', 'now'), style: TextStyle(fontSize: 11.5, color: c.muted)),
                    ]),
                    const SizedBox(height: 2),
                    Text(widget.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.text)),
                    if (widget.body.isNotEmpty) Text(widget.body, style: TextStyle(fontSize: 14, color: c.text)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kompyuter brauzerida ilovani telefon ramkasida ko'rsatadi (demo uchun).
/// Telefonda yoki tor oynada — to'liq ekran.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width < 600 || mq.size.height < 760) return child;
    const size = Size(390, 844);
    final scale = ((mq.size.height - 48) / size.height).clamp(.7, 1.0);
    return ColoredBox(
      color: const Color(0xFFE9E8E3),
      child: Center(
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: size.width + 16,
            height: size.height + 16,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kInk,
              borderRadius: BorderRadius.circular(52),
              boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 60, offset: Offset(0, 30))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(44),
              child: MediaQuery(
                data: mq.copyWith(size: size, padding: const EdgeInsets.only(top: 34, bottom: 20), viewPadding: const EdgeInsets.only(top: 34, bottom: 20)),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
