import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'data.dart';
import 'monet.dart';
import 'quiz.dart';
import 'ui.dart';

// ---------------------------------------------------------------- lessons list

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});
  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
    Ads.maybeShowInterstitial();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      appBar: appBar('دروس A1'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: Content.lessons.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final l = Content.lessons[i];
          final m = Progress.lessonMastered(l);
          final quiz = Progress.lessonQuiz['$i'];
          return Panel(
            onTap: () => _go(PracticeScreen(words: l.words, title: 'درس ${i + 1}: ${l.title}', lesson: l)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(l.words.first.card, width: 56, height: 56, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('درس ${i + 1}: ${l.title}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('$m من ${l.words.length} كلمات${quiz != null ? ' · الاختبار $quiz%' : ''}',
                      style: const TextStyle(color: kMute, fontSize: 13)),
                  const SizedBox(height: 6),
                  ProgressBar(m / l.words.length),
                ]),
              ),
              IconButton(
                tooltip: 'اختبار الدرس',
                icon: const Icon(Icons.fact_check_outlined, color: kNeon),
                onPressed: () => _go(QuizScreen.lesson(l)),
              ),
            ]),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- pronunciation review

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  @override
  Widget build(BuildContext context) {
    final weak = Content.words.where((w) => Progress.scores.containsKey(w.en) && Progress.scores[w.en]! < 80).toList()
      ..sort((a, b) => Progress.scores[a.en]!.compareTo(Progress.scores[b.en]!));
    final good = Content.words.where((w) => (Progress.scores[w.en] ?? 0) >= 80).toList();
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      appBar: appBar('مراجعة النطق'),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          child: Column(children: [
            Text('${weak.length}', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: kWarn)),
            const Text('كلمة محتاجة تتنطق أحسن', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 14),
            GlowButton(
              label: weak.isEmpty ? 'مفيش كلمات للمراجعة دلوقتي' : 'راجع الكلمات دي',
              icon: Icons.mic_rounded,
              onTap: weak.isEmpty
                  ? null
                  : () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeScreen(words: weak, title: 'مراجعة النطق')));
                      if (mounted) setState(() {});
                    },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        if (weak.isEmpty && good.isEmpty)
          const Panel(child: Text('ابدأ الدروس الأول، والكلمات اللي نطقك فيها يحتاج تحسين هتظهر هنا.', textAlign: TextAlign.center)),
        for (final w in weak) _row(w),
        if (good.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('كلمات نطقتها صح (${good.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          GlowButton(
            label: 'راجع الكلمات اللي اتعلمتها',
            icon: Icons.replay_rounded,
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeScreen(words: good, title: 'مراجعة الكلمات')));
              if (mounted) setState(() {});
            },
          ),
        ],
      ]),
    );
  }

  Widget _row(Word w) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset(w.card, width: 44, height: 44, fit: BoxFit.cover)),
            const SizedBox(width: 12),
            Expanded(child: enText(w.en, align: TextAlign.start)),
            Text(w.ar, style: const TextStyle(color: kMute)),
            const SizedBox(width: 12),
            Text('${Progress.scores[w.en]}', style: const TextStyle(color: kWarn, fontWeight: FontWeight.w900, fontSize: 18)),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- practice (video right, picture left)

class PracticeScreen extends StatefulWidget {
  final List<Word> words;
  final String title;
  final Lesson? lesson;
  const PracticeScreen({super.key, required this.words, required this.title, this.lesson});
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  int i = 0;
  VideoPlayerController? _vc;
  bool _videoOk = false;
  bool _listening = false;
  int? _score;
  String _heard = '';
  String _hint = 'اسمع الكلمة، وبعدين دوس على الميكروفون وقولها';

  Word get w => widget.words[i];

  @override
  void initState() {
    super.initState();
    _loadVideo();
  }

  bool get _locked => !Premium.active.value;

  Future<void> _loadVideo() async {
    final old = _vc;
    _vc = null;
    _videoOk = false;
    await old?.dispose();
    if (_locked) {
      if (mounted) setState(() {});
      return;
    }
    final c = VideoPlayerController.asset(w.video);
    _vc = c;
    try {
      await c.initialize();
      if (!mounted || _vc != c) return;
      setState(() => _videoOk = true);
    } catch (_) {
      if (mounted) setState(() => _videoOk = false);
    }
  }

  @override
  void dispose() {
    _vc?.dispose();
    Ear.stop();
    Voice.stop();
    super.dispose();
  }

  Future<void> _play({bool slow = false}) async {
    final c = _vc;
    if (!_locked && _videoOk && c != null) {
      try {
        await c.setPlaybackSpeed(slow ? 0.6 : 1.0);
        await c.seekTo(Duration.zero);
        await c.play();
        return;
      } catch (_) {}
    }
    await Voice.say(w.en, slow: slow);
  }

  Future<void> _openPremium() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
    if (!mounted) return;
    await _loadVideo();
  }

  Future<void> _listen() async {
    if (_listening) {
      await Ear.stop();
      return;
    }
    await _vc?.pause();
    setState(() {
      _listening = true;
      _score = null;
      _hint = 'بسمعك… قول الكلمة دلوقتي';
    });
    final ok = await Ear.init();
    if (!ok) {
      setState(() {
        _listening = false;
        _hint = 'التعرّف على الصوت مش متاح. اسمح للتطبيق باستخدام الميكروفون، واتأكد إن خدمة Google للكلام شغالة.';
      });
      return;
    }
    final heard = await Ear.listenOnce();
    if (!mounted) return;
    if (heard.isEmpty) {
      setState(() {
        _listening = false;
        _hint = 'مسمعتش حاجة، جرّب تاني بصوت أوضح';
      });
      return;
    }
    final s = Ear.score(heard, w.en);
    await Progress.saveScore(w.en, s);
    if (!mounted) return;
    setState(() {
      _listening = false;
      _score = s;
      _heard = heard.first.text;
      _hint = '';
    });
  }

  Future<void> _move(int d) async {
    final n = i + d;
    if (n < 0) return;
    if (n >= widget.words.length) {
      await _finish();
      return;
    }
    setState(() {
      i = n;
      _score = null;
      _heard = '';
      _hint = 'اسمع الكلمة، وبعدين دوس على الميكروفون وقولها';
    });
    await _loadVideo();
  }

  Future<void> _finish() async {
    final l = widget.lesson;
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('خلّصت الكلمات 🎉', textAlign: TextAlign.center),
        content: Text(l != null ? 'تحب تختبر نفسك في كلمات الدرس ده؟' : 'برافو، كمّل كده!', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('رجوع', style: TextStyle(color: kMute))),
          if (l != null) GlowButton(label: 'اختبار الدرس', expand: false, onTap: () => Navigator.pop(c, true)),
        ],
      ),
    );
    if (!mounted) return;
    if (go == true && l != null) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => QuizScreen.lesson(l)));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _vc;
    return Scaffold(
      appBar: appBar(widget.title),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Text('${i + 1} / ${widget.words.length}', textAlign: TextAlign.center, style: const TextStyle(color: kMute)),
          const SizedBox(height: 8),
          // RTL row: first child sits on the right (video), second on the left (picture).
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: GestureDetector(
                onTap: _locked ? _openPremium : () => _play(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: (_videoOk && c != null && c.value.aspectRatio > 0) ? c.value.aspectRatio : 9 / 16,
                    child: Container(
                      color: const Color(0xFF121A3A),
                      child: _locked
                          ? Stack(fit: StackFit.expand, children: [
                              Image.asset(w.card, fit: BoxFit.cover, color: Colors.black.withValues(alpha: 0.55), colorBlendMode: BlendMode.darken),
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.lock_rounded, color: Color(0xFFFFC94A), size: 40),
                                    SizedBox(height: 6),
                                    Text('فيديو النطق\nللمشتركين', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                                    SizedBox(height: 4),
                                    Text('اضغط للاشتراك', style: TextStyle(color: kNeon, fontSize: 12)),
                                  ]),
                                ),
                              ),
                            ])
                          : (_videoOk && c != null)
                              ? VideoPlayer(c)
                              : const Center(child: Icon(Icons.play_circle_outline, color: kMute, size: 48)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kNeon, width: 2),
                  boxShadow: [BoxShadow(color: kPurple.withValues(alpha: 0.3), blurRadius: 18)],
                ),
                clipBehavior: Clip.antiAlias,
                child: AspectRatio(aspectRatio: 1, child: Image.asset(w.card, fit: BoxFit.cover)),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          enText(w.en, size: 42, weight: FontWeight.w800),
          const SizedBox(height: 2),
          Text(w.ar, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kBlue)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            RoundGlow(icon: Icons.volume_up_rounded, tooltip: 'اسمع الكلمة', onTap: () => _play()),
            const SizedBox(width: 22),
            RoundGlow(icon: Icons.mic_rounded, tooltip: 'سجّل نطقك', size: 92, active: _listening, onTap: _listen),
            const SizedBox(width: 22),
            RoundGlow(icon: Icons.slow_motion_video_rounded, tooltip: 'اسمعها ببطء', onTap: () => _play(slow: true)),
          ]),
          const SizedBox(height: 12),
          if (_hint.isNotEmpty) Text(_hint, textAlign: TextAlign.center, style: const TextStyle(color: kMute)),
          if (_score != null) _result(_score!),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: i == 0 ? null : () => _move(-1),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kInk,
                  side: const BorderSide(color: kLine),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: const Text('السابقة', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: GlowButton(label: i == widget.words.length - 1 ? 'إنهاء' : 'الكلمة التالية', onTap: () => _move(1)),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _result(int s) {
    final ok = s >= 80, mid = s >= 55;
    final col = ok ? kGood : (mid ? kWarn : kBad);
    return Panel(
      child: Row(children: [
        SizedBox(
          width: 70,
          height: 70,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: s / 100, strokeWidth: 8, color: col, backgroundColor: kCard2),
            Text('$s', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ok ? 'ممتاز! نطقك واضح 👏' : (mid ? 'قريب جدًا!' : 'حاول تاني'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: col)),
            if (_heard.isNotEmpty) Text('سمعتك بتقول: $_heard', style: const TextStyle(color: kMute)),
            if (!ok) const Text('اسمعها ببطء وركّز على حركة بُق المعلّمة.', style: TextStyle(color: kMute)),
          ]),
        ),
      ]),
    );
  }
}
