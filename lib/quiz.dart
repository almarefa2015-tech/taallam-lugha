import 'dart:math';

import 'package:flutter/material.dart';

import 'data.dart';
import 'ui.dart';

enum QKind { picture, toArabic, toEnglish, listen, grammar }

class QItem {
  final QKind kind;
  final Word? word;
  final String prompt;
  final List<String> options;
  final int answer;
  QItem(this.kind, this.word, this.prompt, this.options, this.answer);
}

class QuizScreen extends StatefulWidget {
  final Lesson? lesson;
  final bool levelTest;
  const QuizScreen.lesson(Lesson this.lesson, {super.key}) : levelTest = false;
  const QuizScreen.levelTest({super.key})
      : lesson = null,
        levelTest = true;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _rnd = Random();
  late List<QItem> qs;
  int i = 0, correct = 0;
  int? picked;
  bool done = false;

  @override
  void initState() {
    super.initState();
    qs = _build();
  }

  List<T> _pick<T>(List<T> from, int n, {T? except}) {
    final pool = from.where((e) => e != except).toList()..shuffle(_rnd);
    return pool.take(n).toList();
  }

  QItem _wordQ(Word w, QKind kind) {
    final others = _pick(Content.words, 3, except: w);
    final opts = [w, ...others]..shuffle(_rnd);
    final ans = opts.indexOf(w);
    switch (kind) {
      case QKind.toArabic:
        return QItem(kind, w, 'إيه معنى الكلمة دي؟', opts.map((e) => e.ar).toList(), ans);
      case QKind.toEnglish:
        return QItem(kind, w, 'اختار الكلمة الإنجليزي لـ «${w.ar}»', opts.map((e) => e.en).toList(), ans);
      case QKind.listen:
        return QItem(kind, w, 'اسمع واختار الكلمة اللي اتقالت', opts.map((e) => e.en).toList(), ans);
      default:
        return QItem(QKind.picture, w, 'إيه الكلمة اللي في الصورة؟', opts.map((e) => e.en).toList(), ans);
    }
  }

  List<QItem> _build() {
    const kinds = [QKind.picture, QKind.toArabic, QKind.toEnglish, QKind.listen];
    final out = <QItem>[];
    if (widget.levelTest) {
      final words = _pick(Content.words, 20);
      for (var k = 0; k < words.length; k++) {
        out.add(_wordQ(words[k], kinds[k % kinds.length]));
      }
      final ex = <Exercise>[for (final g in Content.grammar) ...g.exercises.where((e) => e.kind == 'mcq')]..shuffle(_rnd);
      for (final e in ex.take(10)) {
        out.add(QItem(QKind.grammar, null, e.q, e.options, e.answer));
      }
    } else {
      final words = [...widget.lesson!.words]..shuffle(_rnd);
      for (var k = 0; k < words.length; k++) {
        out.add(_wordQ(words[k], kinds[k % kinds.length]));
      }
    }
    out.shuffle(_rnd);
    return out;
  }

  void _choose(int k) {
    if (picked != null) return;
    setState(() {
      picked = k;
      if (k == qs[i].answer) correct++;
    });
  }

  Future<void> _next() async {
    if (i < qs.length - 1) {
      setState(() {
        i++;
        picked = null;
      });
      if (qs[i].kind == QKind.listen) Voice.say(qs[i].word!.en);
      return;
    }
    final pct = (correct * 100 / qs.length).round();
    if (widget.levelTest) {
      await Progress.saveLevelTest(pct);
    } else {
      await Progress.saveLessonQuiz(widget.lesson!, pct);
    }
    setState(() => done = true);
    if (widget.levelTest && pct >= 70 && mounted) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) await maybeAskForRating(context, 'مبروك! نجحت في ${Content.levelName} 🎉');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.levelTest ? 'اختبار ${Content.levelName}' : 'اختبار: ${widget.lesson!.title}';
    return Scaffold(
      appBar: appBar(title),
      body: SafeArea(child: done ? _summary() : _question()),
    );
  }

  Widget _question() {
    final q = qs[i];
    if (i == 0 && q.kind == QKind.listen && picked == null) {
      Future.microtask(() => Voice.say(q.word!.en));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Text('${i + 1} / ${qs.length}', style: const TextStyle(color: kMute)),
        const SizedBox(width: 12),
        Expanded(child: ProgressBar((i + 1) / qs.length)),
      ]),
      const SizedBox(height: 16),
      Text(q.kind == QKind.grammar ? 'اختار الإجابة الصح' : q.prompt,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 14),
      if (q.kind == QKind.picture)
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(q.word!.card, width: 210, height: 210, fit: BoxFit.cover),
          ),
        ),
      if (q.kind == QKind.toArabic) enText(q.word!.en, size: 40, weight: FontWeight.w800),
      if (q.kind == QKind.listen)
        Center(child: RoundGlow(icon: Icons.volume_up_rounded, tooltip: 'اسمع تاني', size: 84, onTap: () => Voice.say(q.word!.en))),
      if (q.kind == QKind.grammar)
        Panel(child: Text(q.prompt, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
      const SizedBox(height: 18),
      for (var k = 0; k < q.options.length; k++) ...[
        _option(q, k),
        const SizedBox(height: 10),
      ],
      if (picked != null) ...[
        const SizedBox(height: 6),
        GlowButton(label: i == qs.length - 1 ? 'النتيجة' : 'التالي', onTap: _next),
      ],
    ]);
  }

  Widget _option(QItem q, int k) {
    Color bg = kCard2;
    if (picked != null) {
      if (k == q.answer) {
        bg = const Color(0xFF1F7A5C);
      } else if (k == picked) {
        bg = const Color(0xFF8A2E3E);
      }
    }
    final isEn = q.kind != QKind.toArabic && !RegExp(r'[\u0600-\u06FF]').hasMatch(q.options[k]);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _choose(k),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
          child: isEn
              ? enText(q.options[k], size: 18, weight: FontWeight.w700)
              : Text(q.options[k], textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _summary() {
    final pct = (correct * 100 / qs.length).round();
    final pass = pct >= 70;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const SizedBox(height: 20),
      Center(
        child: SizedBox(
          width: 150,
          height: 150,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 150,
              height: 150,
              child: CircularProgressIndicator(value: pct / 100, strokeWidth: 12, color: pass ? kGood : kWarn, backgroundColor: kCard2),
            ),
            Text('$pct%', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      Text('$correct إجابة صح من ${qs.length}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
      const SizedBox(height: 18),
      if (widget.levelTest && pass) _certificate(pct),
      if (!pass)
        const Text('محتاج تراجع شوية وتجرب تاني. النجاح من 70%.', textAlign: TextAlign.center, style: TextStyle(color: kMute, fontSize: 16)),
      const SizedBox(height: 18),
      GlowButton(
        label: 'أعد الاختبار',
        icon: Icons.replay_rounded,
        onTap: () => setState(() {
          qs = _build();
          i = 0;
          correct = 0;
          picked = null;
          done = false;
        }),
      ),
      const SizedBox(height: 10),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع', style: TextStyle(color: kMute, fontSize: 16))),
    ]);
  }

  Widget _certificate(int pct) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2F86E6)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: kNeon, width: 2),
          boxShadow: [BoxShadow(color: kPurple.withValues(alpha: 0.5), blurRadius: 24)],
        ),
        child: Column(children: [
          const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC94A), size: 56),
          Text('شهادة إتمام ${Content.levelName} ${Content.level}', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 6),
          Text('بنتيجة $pct%', style: const TextStyle(color: Colors.white, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('شهادة من تطبيق تعلم لغة (مش شهادة رسمية)', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFE0E4FF), fontSize: 13)),
        ]),
      );
}
