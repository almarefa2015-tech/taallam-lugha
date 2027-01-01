import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'data.dart';
import 'feedback.dart';
import 'monet.dart';
import 'quiz.dart';
import 'ui.dart';

// ---------------------------------------------------------------- lessons list

class LessonsScreen extends StatefulWidget {
  final bool embedded;
  const LessonsScreen({super.key, this.embedded = false});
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
    final body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: Content.lessons.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final l = Content.lessons[i];
          final m = Progress.lessonMastered(l);
          final quiz = Progress.lessonQuiz[l.key];
          final isNext = i == Progress.nextLesson;
          final done = m == l.words.length;
          return Panel(
            color: isNext ? const Color(0xE60F2A70) : null,
            onTap: () => _go(PracticeScreen(words: l.words, title: 'درس ${i + 1}: ${l.title}', lesson: l)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(l.words.first.card, width: 56, height: 56, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text('درس ${i + 1}: ${l.title}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                    if (done) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.check_circle_rounded, color: kGood, size: 18)),
                    if (isNext && !done)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(10)),
                        child: const Text('كمّل هنا', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                  ]),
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
      );
    if (widget.embedded) return body;
    return Scaffold(bottomNavigationBar: const AdBanner(), appBar: appBar('دروس ${Content.level}'), body: body);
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
  PronFeedback _fb = PronFeedback.none;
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
    if (_locked || !w.hasVideo) {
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

  /// Shown where the teacher video will go for words that don't have one yet.
  Widget _comingSoon() => Stack(fit: StackFit.expand, children: [
        Opacity(opacity: 0.35, child: Image.asset('assets/images/teacher_locked.webp', fit: BoxFit.cover)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33000000), Color(0xEE02061A)],
            ),
          ),
        ),
        const Center(child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 42)),
        const Positioned(
          left: 6,
          right: 6,
          bottom: 10,
          child: Text('فيديو المعلّمة قريبًا\nاضغط تسمع النطق',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.4)),
        ),
      ]);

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
      _fb = analyse(w.en, heard.map((h) => h.text).toList(), s);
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
      _fb = PronFeedback.none;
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
                onTap: (_locked && w.hasVideo) ? _openPremium : () => _play(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: (_videoOk && c != null && c.value.aspectRatio > 0) ? c.value.aspectRatio : 9 / 16,
                    child: Container(
                      color: const Color(0xFF061033),
                      child: !w.hasVideo
                          ? _comingSoon()
                          : _locked
                          ? Stack(fit: StackFit.expand, children: [
                              Image.asset('assets/images/teacher_locked.webp', fit: BoxFit.cover),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0x22000000), Color(0x66000000), Color(0xDD02061A)],
                                    stops: [0, 0.55, 1],
                                  ),
                                ),
                              ),
                              Center(
                                child: Container(
                                  width: 62,
                                  height: 62,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.45),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
                                    boxShadow: [BoxShadow(color: kBlue.withValues(alpha: 0.6), blurRadius: 18)],
                                  ),
                                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: const Color(0xFFFFC94A), borderRadius: BorderRadius.circular(12)),
                                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.lock_rounded, size: 14, color: Color(0xFF2A1A00)),
                                    SizedBox(width: 3),
                                    Text('للمشتركين', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF2A1A00))),
                                  ]),
                                ),
                              ),
                              const Positioned(
                                left: 6,
                                right: 6,
                                bottom: 10,
                                child: Text('شوف المعلّمة وهي بتنطق\nاضغط للاشتراك',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.4)),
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
          _markedWord(),
          if (w.ipa.isNotEmpty) enText(w.ipa, size: 17, weight: FontWeight.w500, color: kNeon),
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
              child: OutlinedButton.icon(
                onPressed: () => _move(1),
                icon: const Icon(Icons.skip_next_rounded),
                label: Text(i == widget.words.length - 1 ? 'إنهاء' : 'تخطّي', style: const TextStyle(fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kInk,
                  side: const BorderSide(color: kLine),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: (_score != null && _score! < 80)
                  ? GlowButton(label: 'أعد المحاولة', icon: Icons.replay_rounded, onTap: _listen)
                  : GlowButton(
                      label: i == widget.words.length - 1 ? 'إنهاء' : 'الكلمة التالية',
                      icon: Icons.arrow_back_rounded,
                      onTap: () => _move(1)),
            ),
          ]),
          if (i > 0)
            TextButton(onPressed: () => _move(-1), child: const Text('الكلمة السابقة', style: TextStyle(color: kMute))),
        ]),
      ),
    );
  }

  Widget _markedWord() {
    final marks = _score != null && _score! < 80 ? _fb.marks : const <int>{};
    final ok = _score != null && _score! >= 80;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(children: [
          for (var k = 0; k < w.en.length; k++)
            TextSpan(
              text: w.en[k],
              style: TextStyle(
                color: marks.contains(k) ? kBad : (ok ? kGood : kInk),
                decoration: marks.contains(k) ? TextDecoration.underline : null,
                decorationColor: kBad,
                decorationThickness: 2.5,
              ),
            ),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _result(int s) {
    final ok = s >= 80, mid = s >= 55;
    final col = ok ? kGood : (mid ? kWarn : kBad);
    final title = ok ? 'ممتاز! نطقك صح' : (mid ? 'قريب جدًا' : 'غير صحيح');
    final icon = ok ? Icons.check_circle_rounded : (mid ? Icons.error_rounded : Icons.cancel_rounded);
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xF0EEF3FF),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: col.withValues(alpha: 0.45), blurRadius: 22)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: col == kWarn ? const Color(0xFFE08A3C) : (ok ? const Color(0xFF12A577) : const Color(0xFFE0384F)), size: 30),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: ok ? const Color(0xFF12A577) : (mid ? const Color(0xFFD9772A) : const Color(0xFFE0384F)))),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: col.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
            child: Text('$s / 100', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF14204A))),
          ),
        ]),
        const SizedBox(height: 10),
        if (!ok && _fb.sound.isNotEmpty && _fb.sound.startsWith('/'))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: enText('الصوت: ${_fb.sound}', size: 15, weight: FontWeight.w800, color: const Color(0xFF2456D6), align: TextAlign.start),
          ),
        Text(
          ok ? 'برافو! كمّل على الكلمة اللي بعدها.' : _fb.tip,
          style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF1B2447)),
        ),
        if (_heard.isNotEmpty) ...[
          const Divider(height: 22, color: Color(0xFFCCD5EE)),
          Row(children: [
            const Text('سمعتك بتقول: ', style: TextStyle(color: Color(0xFF5A6690))),
            Flexible(child: enText(_heard, size: 16, weight: FontWeight.w700, color: const Color(0xFF14204A), align: TextAlign.start)),
          ]),
        ],
        if (!ok) ...[
          const SizedBox(height: 10),
          Row(children: [
            _miniBtn(Icons.volume_up_rounded, 'اسمع', () => _play()),
            const SizedBox(width: 8),
            _miniBtn(Icons.slow_motion_video_rounded, 'ببطء', () => _play(slow: true)),
          ]),
        ],
      ]),
    );
  }

  Widget _miniBtn(IconData ic, String t, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(border: Border.all(color: const Color(0xFF2F6BFF)), borderRadius: BorderRadius.circular(14)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(ic, color: const Color(0xFF2F6BFF), size: 20),
            const SizedBox(width: 6),
            Text(t, style: const TextStyle(color: Color(0xFF2F6BFF), fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}
