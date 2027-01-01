import 'dart:math';

import 'package:flutter/material.dart';

import 'data.dart';
import 'monet.dart';
import 'ui.dart';

class GrammarListScreen extends StatefulWidget {
  final bool embedded;
  const GrammarListScreen({super.key, this.embedded = false});
  @override
  State<GrammarListScreen> createState() => _GrammarListScreenState();
}

class _GrammarListScreenState extends State<GrammarListScreen> {
  @override
  Widget build(BuildContext context) {
    final g = Content.grammar;
    final body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: g.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, k) {
          if (k == 0) {
            return Panel(
              color: const Color(0xE60F2A70),
              child: Column(children: [
                Text('${Progress.grammarDone.length} من ${g.length} درس', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ProgressBar(g.isEmpty ? 0 : Progress.grammarDone.length / g.length),
                const SizedBox(height: 8),
                const Text('المستوى التاني والتالت من الجرامر جايين في التحديث الجاي', style: TextStyle(color: kMute, fontSize: 13)),
              ]),
            );
          }
          final l = g[k - 1];
          final done = Progress.grammarDone.contains(l.id);
          return Panel(
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GrammarLessonScreen(lesson: l, number: k)));
              if (!mounted) return;
              setState(() {});
              Ads.maybeShowInterstitial();
              if (Progress.grammarDone.length == g.length) {
                await maybeAskForRating(context, 'خلّصت جرامر ${Content.levelName} 🎉');
              }
            },
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: done ? kGood : kCard2, borderRadius: BorderRadius.circular(14)),
                child: done
                    ? const Icon(Icons.check_rounded, color: Colors.white)
                    : Text('$k', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              const Icon(Icons.chevron_left_rounded, color: kBlue),
            ]),
          );
        },
      );
    if (widget.embedded) return body;
    return Scaffold(bottomNavigationBar: const AdBanner(), appBar: appBar('الجرامر – ${Content.levelName}'), body: body);
  }
}

class GrammarLessonScreen extends StatelessWidget {
  final GrammarLesson lesson;
  final int number;
  const GrammarLessonScreen({super.key, required this.lesson, required this.number});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar('درس $number'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Text(lesson.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(lesson.intro, style: const TextStyle(fontSize: 17, height: 1.6)),
        const SizedBox(height: 14),
        for (final p in lesson.points) ...[
          Panel(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.lightbulb_outline_rounded, color: kNeon, size: 20)),
              const SizedBox(width: 10),
              Expanded(child: Text(p, style: const TextStyle(fontSize: 16, height: 1.6))),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        const Text('أمثلة', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final e in lesson.examples) ...[
          Panel(
            onTap: () => Voice.say(e[0]),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              const Icon(Icons.volume_up_rounded, color: kBlue),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  enText(e[0], size: 18, align: TextAlign.left),
                  const SizedBox(height: 2),
                  Text(e[1], style: const TextStyle(color: kMute)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        GlowButton(
          label: 'حل التمارين',
          icon: Icons.edit_note_rounded,
          onTap: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => GrammarExerciseScreen(lesson: lesson))),
        ),
      ]),
    );
  }
}

class GrammarExerciseScreen extends StatefulWidget {
  final GrammarLesson lesson;
  const GrammarExerciseScreen({super.key, required this.lesson});
  @override
  State<GrammarExerciseScreen> createState() => _GrammarExerciseScreenState();
}

class _GrammarExerciseScreenState extends State<GrammarExerciseScreen> {
  int i = 0, correct = 0;
  int? picked;
  bool? orderOk;
  List<String> pool = [];
  List<String> built = [];
  bool done = false;

  List<Exercise> get ex => widget.lesson.exercises;

  @override
  void initState() {
    super.initState();
    _prep();
  }

  void _prep() {
    picked = null;
    orderOk = null;
    built = [];
    final e = ex[i];
    if (e.kind == 'order') {
      pool = e.answerText.split(' ')..shuffle(Random());
      if (pool.join(' ') == e.answerText && pool.length > 1) {
        pool = pool.reversed.toList();
      }
    }
  }

  String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r"[^a-z' ]"), '').replaceAll(RegExp(r'\s+'), ' ').trim();

  void _checkOrder() {
    final ok = _norm(built.join(' ')) == _norm(ex[i].answerText);
    setState(() {
      orderOk = ok;
      if (ok) correct++;
    });
  }

  Future<void> _next() async {
    if (i < ex.length - 1) {
      setState(() {
        i++;
        _prep();
      });
      return;
    }
    final pct = (correct * 100 / ex.length).round();
    if (pct >= 60) await Progress.markGrammar(widget.lesson.id);
    setState(() => done = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar('تمارين: ${widget.lesson.title}'),
      body: SafeArea(child: done ? _summary() : _body()),
    );
  }

  Widget _body() {
    final e = ex[i];
    final answered = e.kind == 'mcq' ? picked != null : orderOk != null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Text('${i + 1} / ${ex.length}', style: const TextStyle(color: kMute)),
        const SizedBox(width: 12),
        Expanded(child: ProgressBar((i + 1) / ex.length)),
      ]),
      const SizedBox(height: 18),
      if (e.kind == 'mcq') ...[
        Panel(child: Text(e.q, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
        const SizedBox(height: 16),
        for (var k = 0; k < e.options.length; k++) ...[
          _opt(e, k),
          const SizedBox(height: 10),
        ],
      ] else ...[
        const Text('رتّب الكلمات علشان تكوّن الجملة دي بالإنجليزي:', textAlign: TextAlign.center, style: TextStyle(color: kMute)),
        const SizedBox(height: 8),
        Text(e.ar, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: orderOk == null ? kLine : (orderOk! ? kGood : kBad), width: 2),
            ),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (var k = 0; k < built.length; k++)
                _chip(built[k], () {
                  if (orderOk != null) return;
                  setState(() => pool.add(built.removeAt(k)));
                }),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            for (var k = 0; k < pool.length; k++)
              _chip(pool[k], () {
                if (orderOk != null) return;
                setState(() => built.add(pool.removeAt(k)));
              }, light: true),
          ]),
        ),
        const SizedBox(height: 16),
        if (orderOk == null) GlowButton(label: 'تأكّد', onTap: pool.isEmpty ? _checkOrder : null),
        if (orderOk == false) ...[
          const Text('الإجابة الصح:', textAlign: TextAlign.center, style: TextStyle(color: kMute)),
          enText(e.answerText, size: 19, color: kGood),
        ],
      ],
      if (answered) ...[
        const SizedBox(height: 14),
        GlowButton(label: i == ex.length - 1 ? 'النتيجة' : 'التالي', onTap: _next),
      ],
    ]);
  }

  Widget _chip(String t, VoidCallback onTap, {bool light = false}) => Material(
        color: light ? kCard2 : const Color(0xFF2F4E8F),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
          ),
        ),
      );

  Widget _opt(Exercise e, int k) {
    Color bg = kCard2;
    if (picked != null) {
      if (k == e.answer) {
        bg = const Color(0xFF1F7A5C);
      } else if (k == picked) {
        bg = const Color(0xFF8A2E3E);
      }
    }
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (picked != null) return;
          setState(() {
            picked = k;
            if (k == e.answer) correct++;
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
          child: Text(e.options[k], textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _summary() {
    final pct = (correct * 100 / ex.length).round();
    final pass = pct >= 60;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const SizedBox(height: 20),
      Icon(pass ? Icons.emoji_events_rounded : Icons.refresh_rounded, size: 80, color: pass ? const Color(0xFFFFC94A) : kWarn),
      const SizedBox(height: 10),
      Text('$correct من ${ex.length} صح', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      Text(pass ? 'برافو! الدرس اتسجّل إنه خلص ✅' : 'راجع الشرح وجرب تاني، محتاج 60% علشان الدرس يخلص.',
          textAlign: TextAlign.center, style: const TextStyle(color: kMute, fontSize: 16)),
      const SizedBox(height: 22),
      GlowButton(
        label: 'أعد التمارين',
        icon: Icons.replay_rounded,
        onTap: () => setState(() {
          i = 0;
          correct = 0;
          done = false;
          _prep();
        }),
      ),
      const SizedBox(height: 10),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع للدروس', style: TextStyle(color: kMute, fontSize: 16))),
    ]);
  }
}
