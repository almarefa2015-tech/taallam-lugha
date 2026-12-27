import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data.dart';
import 'grammar.dart';
import 'monet.dart';
import 'placement.dart';
import 'practice.dart';
import 'quiz.dart';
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
        scaffoldBackgroundColor: kBg,
        textTheme: ThemeData.dark().textTheme.apply(bodyColor: kInk, displayColor: kInk),
      ),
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
        pageBuilder: (_, __, ___) => const HomeScreen(),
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
          gradient: RadialGradient(colors: [Color(0xFF2B3388), Color(0xFF0B1026)], radius: 0.9),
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

// ---------------------------------------------------------------- home

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
    Ads.maybeShowInterstitial();
  }

  @override
  Widget build(BuildContext context) {
    final total = Content.words.length;
    final mastered = Progress.mastered;
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: kButtonGradient,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: kNeon, width: 2),
                  boxShadow: [BoxShadow(color: kPurple.withValues(alpha: 0.6), blurRadius: 16)],
                ),
                child: const Text('ل', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Text(kAppName, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
              _chip('⭐ ${Progress.xp}'),
              IconButton(onPressed: () => _go(const AboutScreen()), icon: const Icon(Icons.info_outline, color: kMute), tooltip: 'عن التطبيق'),
            ]),
            const SizedBox(height: 14),
            Panel(
              color: const Color(0xFF1E2766),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('مستوى A1 – مبتدئ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('نطقت $mastered من $total كلمة صح', style: const TextStyle(color: Color(0xFFC3C9F0))),
                const SizedBox(height: 10),
                ProgressBar(total == 0 ? 0 : mastered / total),
                const SizedBox(height: 14),
                GlowButton(label: 'ابدأ الدروس', icon: Icons.play_arrow_rounded, onTap: () => _go(const LessonsScreen())),
              ]),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<bool>(
              valueListenable: Premium.active,
              builder: (_, on, __) => _tile(
                  Icons.workspace_premium_rounded,
                  on ? 'إنت مشترك ✅' : 'افتح فيديوهات النطق',
                  on ? 'الفيديوهات مفتوحة ومن غير إعلانات' : 'فيديو لكل كلمة ومن غير إعلانات – اشتراك شهري أو سنوي',
                  const Color(0xFFE0A82E),
                  () => _go(const PremiumScreen())),
            ),
            if (Progress.placementLevel.isEmpty) ...[
              const SizedBox(height: 12),
              _tile(Icons.quiz_outlined, 'اختبار تحديد المستوى', 'كمّل الحروف الناقصة والجمل وأعرف مستواك', const Color(0xFFFFB38A),
                  () => _go(const PlacementScreen())),
            ],
            const SizedBox(height: 22),
            const Text('اتعلم واتدرب', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            _tile(Icons.record_voice_over_rounded, 'مراجعة النطق', 'الكلمات اللي محتاجة تتنطق أحسن', kBlue, () => _go(const ReviewScreen())),
            const SizedBox(height: 10),
            _tile(Icons.menu_book_rounded, 'الجرامر – المستوى الأول', '${Progress.grammarDone.length} من ${Content.grammar.length} درس',
                const Color(0xFF7C8CFF), () => _go(const GrammarListScreen())),
            const SizedBox(height: 10),
            _tile(Icons.workspace_premium_rounded, 'اختبار المستوى الأول',
                Progress.levelTestBest > 0 ? 'أعلى نتيجة: ${Progress.levelTestBest}%' : 'اختبر نفسك في كل مستوى A1', kPurple,
                () => _go(const QuizScreen.levelTest())),
            if (Progress.placementLevel.isNotEmpty) ...[
              const SizedBox(height: 10),
              _tile(Icons.quiz_outlined, 'اختبار تحديد المستوى', 'نتيجتك: ${Progress.placementLevel} – تقدر تعيده', const Color(0xFFFFB38A),
                  () => _go(const PlacementScreen())),
            ],
            const SizedBox(height: 22),
            const Text('المستويات الجاية', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final l in const [['A2', 'أساسي'], ['B1', 'متوسط'], ['B2', 'فوق المتوسط']]) ...[
              Panel(
                child: Row(children: [
                  _badge(l[0], kCard2),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l[1], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                  const Text('قريبًا', style: TextStyle(color: kMute)),
                  const SizedBox(width: 6),
                  const Icon(Icons.lock_outline, color: kMute, size: 20),
                ]),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLine)),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Widget _badge(String t, Color c) => Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(16)),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
      );

  Widget _tile(IconData icon, String title, String sub, Color c, VoidCallback onTap) => Panel(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 12)],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(color: kMute, fontSize: 14)),
            ]),
          ),
          const Icon(Icons.chevron_left_rounded, color: kBlue, size: 30),
        ]),
      );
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
