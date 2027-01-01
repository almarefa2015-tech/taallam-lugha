import 'package:flutter/material.dart';

import 'data.dart';
import 'placement.dart';
import 'shell.dart';
import 'ui.dart';

/// First-launch questions, then "your learning path is ready".
class OnboardingScreen extends StatefulWidget {
  final bool editing; // opened again from the profile to change the plan
  const OnboardingScreen({super.key, this.editing = false});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Opt {
  final String id, emoji, title, sub;
  const _Opt(this.id, this.emoji, this.title, [this.sub = '']);
}

const _goals = [
  _Opt('career', '💼', 'شغلي ومستقبلي'),
  _Opt('study', '📖', 'الدراسة والمدرسة'),
  _Opt('travel', '🏝️', 'السفر'),
  _Opt('abroad', '✈️', 'هسافر أعيش برّه'),
  _Opt('people', '🤝', 'أتكلم مع الناس'),
  _Opt('fun', '🎬', 'أفهم الأفلام والأغاني'),
];

const _levels = [
  _Opt('A1', '🚶', 'مبتدئ – A1', 'بعرف كلمات قليلة أو مبعرفش خالص'),
  _Opt('A2', '🛵', 'أساسي – A2', 'بقدر أعرّف نفسي وأقول جمل بسيطة'),
  _Opt('B1', '🏍️', 'متوسط – B1', 'بتكلم عن حاجات يومية بسهولة'),
  _Opt('B2', '🚗', 'فوق المتوسط – B2', 'بتكلم بطلاقة في أغلب المواضيع'),
  _Opt('test', '🧭', 'مش متأكد – اختبرني', 'اختبار تحديد مستوى قصير'),
];

const _plans = [
  _Opt('10', '🌱', 'خفيف', '10 دقايق في اليوم'),
  _Opt('15', '🔥', 'عادي', '15 دقيقة في اليوم'),
  _Opt('20', '🚀', 'مكثّف', '20 دقيقة في اليوم'),
];

String goalTitle(String id) => _goals.firstWhere((g) => g.id == id, orElse: () => const _Opt('', '🎯', 'أتعلم الإنجليزي')).title;
String goalEmoji(String id) => _goals.firstWhere((g) => g.id == id, orElse: () => const _Opt('', '🎯', '')).emoji;

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0; // 0 welcome, 1 goal, 2 level, 3 minutes, 4 summary
  String goal = Progress.goal, level = Progress.selfLevel;
  int minutes = Progress.dailyMinutes;

  @override
  void initState() {
    super.initState();
    if (widget.editing) step = 1;
  }

  bool get _canNext => switch (step) { 1 => goal.isNotEmpty, 2 => level.isNotEmpty, _ => true };

  Future<void> _next() async {
    if (step < 4) {
      setState(() => step++);
      return;
    }
    await Progress.savePlan(goal: goal, level: level, minutes: minutes);
    if (level == 'A2' || level == 'B1' || level == 'B2') await Progress.setLevel('A2');
    if (!mounted) return;
    if (widget.editing) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false);
    if (level == 'test') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlacementScreen()));
    }
  }

  void _back() {
    if (step == 0 || (widget.editing && step == 1)) {
      if (widget.editing) Navigator.of(context).pop();
      return;
    }
    setState(() => step--);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: step == 0 || (widget.editing && step == 1),
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            if (step > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(children: [
                  IconButton(onPressed: _back, icon: const Icon(Icons.arrow_forward_rounded, color: kInk)),
                  Expanded(child: ProgressBar(step / 4)),
                ]),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: KeyedSubtree(key: ValueKey(step), child: _page()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
              child: GlowButton(
                label: switch (step) { 0 => 'يلا نبدأ', 4 => 'أكّد وابدأ التعلّم', _ => 'متابعة' },
                onTap: _canNext ? _next : null,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _orb(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(center: Alignment(-0.3, -0.4), colors: [Color(0xFFCFE6FF), Color(0xFF3D7BFF), Color(0xFF0B2A8A)]),
          boxShadow: [BoxShadow(color: kBlue.withValues(alpha: 0.7), blurRadius: 50, spreadRadius: 4)],
          border: Border.all(color: kNeon, width: 3),
        ),
        alignment: Alignment.center,
        child: Text('Aa', style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w900, color: Colors.white)),
      );

  Widget _head(String title, String sub) => Column(children: [
        const SizedBox(height: 18),
        _orb(96),
        const SizedBox(height: 22),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: kMute, fontSize: 15)),
        const SizedBox(height: 20),
      ]);

  Widget _choice(_Opt o, bool sel, VoidCallback onTap, {bool tall = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: tall ? 16 : 14),
            decoration: BoxDecoration(
              color: sel ? const Color(0xE60F2A70) : kCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: sel ? kNeon : kLine, width: sel ? 2 : 1),
              boxShadow: sel ? [BoxShadow(color: kBlue.withValues(alpha: 0.5), blurRadius: 18)] : null,
            ),
            child: Row(children: [
              Text(o.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  if (o.sub.isNotEmpty) Text(o.sub, style: const TextStyle(color: kMute, fontSize: 13.5)),
                ]),
              ),
              if (sel) const Icon(Icons.check_circle_rounded, color: kNeon),
            ]),
          ),
        ),
      );

  Widget _page() {
    switch (step) {
      case 0:
        return ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 40),
          Center(child: _orb(150)),
          const SizedBox(height: 34),
          const Text('أهلًا بيك في «تعلم لغة»', textAlign: TextAlign.center, style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          const Text('هنسألك 3 أسئلة صغيرين علشان نعملك خطة تعلّم على مقاسك.',
              textAlign: TextAlign.center, style: TextStyle(color: kMute, fontSize: 16, height: 1.5)),
          const SizedBox(height: 26),
          for (final f in const [
            ['🎥', 'فيديو لمعلّمة بتنطق كل كلمة'],
            ['🎙️', 'التطبيق بيسمعك ويقولك غلطت في أنهي حرف'],
            ['✍️', 'جرامر واختبارات وشهادة'],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  Text(f[0], style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(f[1], style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700))),
                ]),
              ),
            ),
        ]);
      case 1:
        return ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          _head('ليه عايز تتعلم إنجليزي؟', 'هنختار لك الكلمات والأمثلة حسب هدفك'),
          for (final g in _goals) _choice(g, goal == g.id, () => setState(() => goal = g.id)),
        ]);
      case 2:
        return ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          _head('مستواك في الإنجليزي إيه؟', 'مش مشكلة لو مش متأكد، نقدر نختبرك'),
          for (final l in _levels) _choice(l, level == l.id, () => setState(() => level = l.id), tall: true),
        ]);
      case 3:
        return ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          _head('اعمل خطة تدريب يومية', 'شوية كل يوم أحسن من كتير مرة واحدة'),
          for (final p in _plans) _choice(p, minutes == int.parse(p.id), () => setState(() => minutes = int.parse(p.id)), tall: true),
        ]);
      default:
        final lv = _levels.firstWhere((l) => l.id == level, orElse: () => _levels.first);
        return ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          _head('مسار تعلّمك جاهز!', 'معمول على حسب هدفك ومستواك ووقتك'),
          _sum('مستواك', level == 'test' ? 'هنحدده دلوقتي باختبار قصير' : lv.title, lv.emoji),
          _sum('هدفك', goalTitle(goal), goalEmoji(goal)),
          _sum('خطتك اليومية', '$minutes دقيقة – حوالي $minutes كلمة في اليوم', '⏱️'),
          _sum('هتركّز على', 'النطق • الكلمات • الجرامر • الاختبارات', '🎯'),
          if (level != 'A1' && level != 'test')
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('المتاح دلوقتي المستوى الأول A1 والمستوى التاني A2. هنبدأك من المستوى اللي يناسبك، والمستويات الأعلى جاية قريب.',
                  textAlign: TextAlign.center, style: TextStyle(color: kMute, fontSize: 13.5)),
            ),
        ]);
    }
  }

  Widget _sum(String label, String value, String emoji) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          child: Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(color: kMute, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
        ),
      );
}
