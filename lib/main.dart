import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data.dart';
import 'monet.dart';
import 'onboarding.dart';
import 'shell.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const TaallamApp());
}

class TaallamApp extends StatelessWidget {
  const TaallamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: kBlue, brightness: Brightness.dark, surface: kCard),
        scaffoldBackgroundColor: Colors.transparent,
        canvasColor: kBg,
        textTheme: ThemeData.dark().textTheme.apply(bodyColor: kInk, displayColor: kInk),
      ),
      builder: (context, child) => GlowBackground(child: child ?? const SizedBox()),
      home: const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------- studio intro

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await Future.wait([Content.load(), Progress.load(), Future.delayed(const Duration(milliseconds: 1800))]);
      await Premium.init().timeout(const Duration(seconds: 6), onTimeout: () {});
      Ads.init();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => Progress.onboarded ? const MainShell() : const OnboardingScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ));
    } catch (e) {
      setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(colors: [Color(0xFF1A4FD8), Color(0x0002061A)], radius: 0.8),
        ),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('NSS',
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  color: Colors.white,
                  shadows: [Shadow(color: kPurple.withValues(alpha: 0.9), blurRadius: 24), const Shadow(color: kBlue, blurRadius: 6)],
                )),
            const SizedBox(height: 6),
            const Text('Nile Safe Studio', style: TextStyle(fontSize: 17, color: Color(0xFFC3C9F0), letterSpacing: 1)),
            if (error != null)
              Padding(padding: const EdgeInsets.all(24), child: Text(error!, style: const TextStyle(color: kBad))),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- about

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar('عن التطبيق'),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          child: Column(children: [
            const Text(kAppName, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text('تعلّم الإنجليزي بالصور والنطق', style: TextStyle(color: kMute)),
            const SizedBox(height: 12),
            const Text('من إنتاج Nile Safe Studio (NSS)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            const Text(
              'الشهادة اللي بتاخدها من التطبيق بعد اختبار المستوى شهادة من التطبيق نفسه، ومش شهادة رسمية.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kMute, fontSize: 14),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          onTap: () => openUrl('mailto:$kSupportEmail'),
          child: Row(children: [
            const Icon(Icons.mail_outline, color: kBlue),
            const SizedBox(width: 10),
            const Expanded(child: Text('الدعم والاقتراحات', style: TextStyle(fontWeight: FontWeight.w700))),
            Flexible(child: enText(kSupportEmail, size: 13, color: kMute)),
          ]),
        ),
        const SizedBox(height: 10),
        Panel(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumScreen())),
          child: const Row(children: [
            Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC94A)),
            SizedBox(width: 10),
            Expanded(child: Text('الاشتراك (فتح الفيديوهات وإلغاء الإعلانات)', style: TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
        const SizedBox(height: 10),
        Panel(
          onTap: () => openUrl(kPrivacyUrl),
          child: const Row(children: [
            Icon(Icons.privacy_tip_outlined, color: kBlue),
            SizedBox(width: 10),
            Expanded(child: Text('سياسة الخصوصية', style: TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
        const SizedBox(height: 10),
        Panel(
          onTap: () async {
            await Progress.setRated();
            await openUrl(kPlayUrl);
          },
          child: const Row(children: [
            Icon(Icons.star_rounded, color: Color(0xFFFFC94A)),
            SizedBox(width: 10),
            Expanded(child: Text('قيّم التطبيق على جوجل بلاي', style: TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
      ]),
    );
  }
}
