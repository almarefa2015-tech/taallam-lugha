import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:video_player/video_player.dart';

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
  VideoPlayerController? _intro;
  bool _introReady = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _playIntro();
    _start();
  }

  // NSS animated logo (about 3 s, silent). If it can't play, the still logo shows instead.
  Future<void> _playIntro() async {
    final c = VideoPlayerController.asset('assets/intro/nss_intro.mp4');
    _intro = c;
    try {
      await c.initialize().timeout(const Duration(seconds: 3));
      await c.setVolume(0);
      if (!mounted) return;
      setState(() => _introReady = true);
      await c.play();
    } catch (_) {
      // keep the still logo
    }
  }

  Future<void> _waitIntroEnd() async {
    final c = _intro;
    final deadline = DateTime.now().add(const Duration(milliseconds: 4200));
    while (mounted && DateTime.now().isBefore(deadline)) {
      if (c == null || !_introReady) {
        // no video: still logo for a short moment
        if (DateTime.now().isAfter(deadline.subtract(const Duration(milliseconds: 2400)))) return;
      } else {
        final v = c.value;
        if (v.hasError || (v.duration > Duration.zero && v.position >= v.duration - const Duration(milliseconds: 120))) return;
      }
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> _start() async {
    try {
      await Future.wait([Content.load(), Progress.load(), _waitIntroEnd()]);
      await Premium.init().timeout(const Duration(seconds: 6), onTimeout: () {});
      Ads.init();
      if (!mounted || _gone) return;
      _gone = true;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => Progress.onboarded ? const MainShell() : const OnboardingScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  void dispose() {
    _intro?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _intro;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (_introReady && c != null)
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
          )
        else
          Center(child: Image.asset('assets/images/nss_logo.webp', width: 320, fit: BoxFit.contain)),
        if (error != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(padding: const EdgeInsets.all(24), child: Text(error!, style: const TextStyle(color: kBad))),
          ),
      ]),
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
