import 'package:flutter/material.dart';

import 'chat.dart';
import 'data.dart';
import 'grammar.dart';
import 'main.dart' show AboutScreen;
import 'monet.dart';
import 'onboarding.dart';
import 'placement.dart';
import 'practice.dart';
import 'quiz.dart';
import 'ui.dart';

/// Main app frame: four tabs at the bottom, banner ad above them for free users.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;

  Future<void> go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
    Ads.maybeShowInterstitial();
  }

  void openTab(int t) => setState(() => tab = t);

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _TodayTab(shell: this),
      _LearnTab(shell: this),
      _TrainTab(shell: this),
      _ProfileTab(shell: this),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const AdBanner(),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xF2040B26),
            border: const Border(top: BorderSide(color: kLine)),
            boxShadow: [BoxShadow(color: kBlue.withValues(alpha: 0.25), blurRadius: 20)],
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.transparent,
              indicatorColor: kBlue.withValues(alpha: 0.35),
              labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                    fontSize: 12.5,
                    fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
                    color: s.contains(WidgetState.selected) ? kInk : kMute,
                  )),
              iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? kNeon : kMute)),
            ),
            child: NavigationBar(
              height: 66,
              elevation: 0,
              selectedIndex: tab,
              onDestinationSelected: openTab,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'اليوم'),
                NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories_rounded), label: 'الدروس'),
                NavigationDestination(icon: Icon(Icons.record_voice_over_outlined), selectedIcon: Icon(Icons.record_voice_over_rounded), label: 'التدريب'),
                NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'حسابي'),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- shared bits

Widget _header(String title, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
      child: Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
        if (trailing != null) trailing,
      ]),
    );

Widget _chip(String t, {Color c = kCard}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLine)),
      child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
    );

Widget _section(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
    );

Widget tile(IconData icon, String title, String sub, Color c, VoidCallback onTap, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: c.withValues(alpha: 0.55), blurRadius: 14)],
            ),
            child: Icon(icon, color: Colors.white, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(color: kMute, fontSize: 13.5)),
            ]),
          ),
          trailing ?? const Icon(Icons.chevron_left_rounded, color: kNeon, size: 28),
        ]),
      ),
    );

// ---------------------------------------------------------------- tab 1: today

class _TodayTab extends StatelessWidget {
  final _MainShellState shell;
  const _TodayTab({required this.shell});

  @override
  Widget build(BuildContext context) {
    final target = Progress.dailyTarget;
    final done = Progress.todayWords.clamp(0, target);
    final li = Progress.nextLesson;
    final l = Content.lessons.isEmpty ? null : Content.lessons[li];
    final weak = Progress.scores.values.where((v) => v < 80).length;
    final hour = DateTime.now().hour;
    final hello = hour < 12 ? 'صباح الخير ☀️' : (hour < 18 ? 'نهارك سعيد 👋' : 'مساء الخير 🌙');
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      _header(hello, trailing: Row(children: [
        _chip('🔥 ${Progress.streak}'),
        const SizedBox(width: 6),
        _chip('⭐ ${Progress.xp}'),
      ])),
      // daily goal
      Panel(
        color: const Color(0xE60F2A70),
        child: Row(children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 92,
                height: 92,
                child: CircularProgressIndicator(
                  value: target == 0 ? 0 : done / target,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  color: done >= target ? kGood : kNeon,
                  backgroundColor: kCard2,
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$done', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                Text('من $target', style: const TextStyle(color: kMute, fontSize: 12)),
              ]),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(done >= target ? 'خلّصت هدف النهارده 🎉' : 'هدفك النهارده', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(done >= target ? 'برافو! تقدر تكمّل لو عايز.' : 'انطق $target كلمة صح (${Progress.dailyMinutes} دقيقة)',
                  style: const TextStyle(color: Color(0xFFC6D6FF))),
              const SizedBox(height: 4),
              Text(Progress.streak > 0 ? 'بقالك ${Progress.streak} يوم ورا بعض 🔥' : 'ابدأ النهارده سلسلة أيامك 🔥',
                  style: const TextStyle(color: kMute, fontSize: 13)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      // continue lesson
      if (l != null)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(l.words.first.card, width: 70, height: 70, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('كمّل من مكانك', style: TextStyle(color: kMute, fontSize: 13)),
                  Text('درس ${li + 1}: ${l.title}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  ProgressBar(Progress.lessonMastered(l) / l.words.length),
                  const SizedBox(height: 4),
                  Text('${Progress.lessonMastered(l)} من ${l.words.length} كلمات', style: const TextStyle(color: kMute, fontSize: 12.5)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            GlowButton(
              label: 'ابدأ التدريب',
              icon: Icons.play_arrow_rounded,
              onTap: () => shell.go(PracticeScreen(words: l.words, title: 'درس ${li + 1}: ${l.title}', lesson: l)),
            ),
          ]),
        ),
      _section('اقتراحات ليك'),
      tile(Icons.smart_toy_rounded, 'اتكلم مع نور 🤖', 'دردش بالإنجليزي بصوتك وهي تصحّحلك', const Color(0xFF7C4DFF), () => openChat(context)),
      if (weak > 0)
        tile(Icons.record_voice_over_rounded, 'راجع نطقك', '$weak كلمة محتاجة تتنطق أحسن', kBlue, () => shell.go(const ReviewScreen())),
      if (Progress.placementLevel.isEmpty)
        tile(Icons.explore_rounded, 'اعرف مستواك', 'اختبار تحديد مستوى في دقايق', const Color(0xFFE08A3C), () => shell.go(const PlacementScreen())),
      tile(Icons.menu_book_rounded, 'درس جرامر', '${Progress.grammarDone.length} من ${Content.grammar.length} درس خلصتهم', const Color(0xFF6C7CFF),
          () => shell.openTab(1)),
      ValueListenableBuilder<bool>(
        valueListenable: Premium.active,
        builder: (_, on, __) => on
            ? const SizedBox()
            : tile(Icons.workspace_premium_rounded, 'افتح فيديوهات النطق', 'فيديو لكل كلمة ومن غير إعلانات', const Color(0xFFE0A82E),
                () => shell.go(const PremiumScreen())),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- tab 2: lessons (words + grammar)

class _LearnTab extends StatefulWidget {
  final _MainShellState shell;
  const _LearnTab({required this.shell});
  @override
  State<_LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends State<_LearnTab> {
  int part = 0;

  Widget _levelPicker() => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLine)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final lv in Content.levels)
            GestureDetector(
              onTap: () async {
                if (lv == Content.level) return;
                await Progress.setLevel(lv);
                widget.shell.refresh();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: lv == Content.level ? kButtonGradient : null,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(lv, style: TextStyle(fontWeight: FontWeight.w900, color: lv == Content.level ? Colors.white : kMute)),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: _header('الدروس', trailing: _levelPicker()),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
          child: Row(children: [
            for (final (k, t) in [(0, 'الكلمات والنطق'), (1, 'الجرامر')])
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => part = k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      gradient: part == k ? kButtonGradient : null,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: part == k ? [BoxShadow(color: kPurple.withValues(alpha: 0.45), blurRadius: 12)] : null,
                    ),
                    child: Text(t, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: part == k ? Colors.white : kMute)),
                  ),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: IndexedStack(index: part, children: [
          LessonsScreen(key: ValueKey('lessons-${Content.level}'), embedded: true),
          GrammarListScreen(key: ValueKey('grammar-${Content.level}'), embedded: true),
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- tab 3: practice & tests

class _TrainTab extends StatelessWidget {
  final _MainShellState shell;
  const _TrainTab({required this.shell});

  @override
  Widget build(BuildContext context) {
    final weak = Progress.scores.values.where((v) => v < 80).length;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      _header('التدريب'),
      _section('المحادثة'),
      tile(Icons.smart_toy_rounded, 'اتكلم مع نور بالذكاء الاصطناعي', 'مطعم • مطار • صاحب جديد • مقابلة شغل', const Color(0xFF7C4DFF),
          () => openChat(context)),
      _section('النطق'),
      tile(Icons.record_voice_over_rounded, 'مراجعة النطق', weak > 0 ? '$weak كلمة محتاجة تتنطق أحسن' : 'الكلمات اللي غلطت فيها هتظهر هنا', kBlue,
          () => shell.go(const ReviewScreen())),
      tile(Icons.shuffle_rounded, 'تدريب سريع', '10 كلمات عشوائية من اللي اتعلمتها', const Color(0xFF2BB6C8), () {
        final pool = [...Content.words]..shuffle();
        shell.go(PracticeScreen(words: pool.take(10).toList(), title: 'تدريب سريع'));
      }),
      _section('الاختبارات'),
      tile(Icons.emoji_events_rounded, 'اختبار ${Content.levelName}', Progress.levelTestBest > 0 ? 'أعلى نتيجة: ${Progress.levelTestBest}%' : 'انجح وخد شهادة ${Content.level}',
          kPurple, () => shell.go(const QuizScreen.levelTest())),
      tile(Icons.explore_rounded, 'اختبار تحديد المستوى',
          Progress.placementLevel.isEmpty ? 'كمّل الحروف الناقصة والجمل' : 'نتيجتك: ${Progress.placementLevel} – تقدر تعيده', const Color(0xFFE08A3C),
          () => shell.go(const PlacementScreen())),
      tile(Icons.fact_check_rounded, 'اختبارات الدروس', 'كل درس ليه اختبار صغير', const Color(0xFF22A979), () => shell.openTab(1)),
      _section('جاي قريب'),
      for (final l in const [['A2', 'أساسي'], ['B1', 'متوسط'], ['B2', 'فوق المتوسط']])
        tile(Icons.lock_outline_rounded, 'المستوى ${l[0]} – ${l[1]}', 'هينزل في التحديثات الجاية', kCard2, () {},
            trailing: const Text('قريبًا', style: TextStyle(color: kMute))),
    ]);
  }
}

// ---------------------------------------------------------------- tab 4: profile

class _ProfileTab extends StatelessWidget {
  final _MainShellState shell;
  const _ProfileTab({required this.shell});

  Widget _stat(String v, String l, String e) => Expanded(
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(children: [
            Text(e, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Text(l, textAlign: TextAlign.center, style: const TextStyle(color: kMute, fontSize: 12)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      _header('حسابي'),
      Row(children: [
        _stat('${Progress.streak}', 'يوم ورا بعض', '🔥'),
        const SizedBox(width: 8),
        _stat('${Progress.mastered}', 'كلمة نطقتها صح', '🎙️'),
        const SizedBox(width: 8),
        _stat('${Progress.xp}', 'نقطة', '⭐'),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _stat('${Progress.grammarDone.length}/${Content.grammar.length}', 'دروس جرامر', '✍️'),
        const SizedBox(width: 8),
        _stat(Progress.placementLevel.isEmpty ? '—' : Progress.placementLevel, 'مستواك', '🧭'),
        const SizedBox(width: 8),
        _stat(Progress.levelTestBest > 0 ? '${Progress.levelTestBest}%' : '—', 'اختبار ${Content.level}', '🏆'),
      ]),
      _section('خطتي'),
      tile(Icons.flag_rounded, goalTitle(Progress.goal), '${Progress.dailyMinutes} دقيقة في اليوم – اضغط للتغيير', kBlue,
          () => shell.go(const OnboardingScreen(editing: true))),
      _section('الاشتراك'),
      ValueListenableBuilder<bool>(
        valueListenable: Premium.active,
        builder: (_, on, __) => tile(Icons.workspace_premium_rounded, on ? 'إنت مشترك ✅' : 'افتح فيديوهات النطق',
            on ? 'الفيديوهات مفتوحة ومن غير إعلانات' : 'شهري أو سنوي – ومن غير إعلانات', const Color(0xFFE0A82E), () => shell.go(const PremiumScreen())),
      ),
      _section('التطبيق'),
      tile(Icons.star_rounded, 'قيّمنا على جوجل بلاي', 'رأيك بيفرق معانا', const Color(0xFFE0A82E), () async {
        await Progress.setRated();
        await openUrl(kPlayUrl);
      }),
      tile(Icons.mail_outline_rounded, 'الدعم والاقتراحات', kSupportEmail, const Color(0xFF2BB6C8), () => openUrl('mailto:$kSupportEmail')),
      tile(Icons.privacy_tip_outlined, 'سياسة الخصوصية', 'إزاي بنتعامل مع بياناتك', const Color(0xFF6C7CFF), () => openUrl(kPrivacyUrl)),
      tile(Icons.info_outline_rounded, 'عن التطبيق', 'من إنتاج Nile Safe Studio (NSS)', kCard2, () => shell.go(const AboutScreen())),
    ]);
  }
}
