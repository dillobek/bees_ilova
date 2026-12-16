import 'package:flutter/material.dart';
import 'app_state.dart';
import 'screens/auth.dart';
import 'theme.dart';

void main() => runApp(const BeesApp());

class BeesApp extends StatelessWidget {
  const BeesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        title: "Bee's Medical",
        debugShowCheckedModeBanner: false,
        themeMode: appState.themeMode,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        builder: (context, child) => PhoneFrame(child: child!),
        home: const WelcomeScreen(),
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
