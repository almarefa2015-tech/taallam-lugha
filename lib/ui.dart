import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';

const String kAppName = 'تعلم لغة';
const String kPackageId = 'com.khaled.taallam_lugha';
const String kPlayUrl = 'https://play.google.com/store/apps/details?id=$kPackageId';
const String kSupportEmail = 'eng.khaled.musician@gmail.com';
const String kPrivacyUrl = 'https://github.com/almarefa2015-tech/taallam-lugha/blob/main/PRIVACY.md';

// Deep night background with glowing electric blue (like a blue nebula).
const Color kBg = Color(0xFF02061A);
const Color kCard = Color(0xD90A1638); // glassy dark navy, lets the glow through a little
const Color kCard2 = Color(0xFF10245A);
const Color kInk = Color(0xFFEAF1FF);
const Color kMute = Color(0xFF9DB0D8);
const Color kBlue = Color(0xFF3D7BFF);
const Color kNeon = Color(0xFF8CC4FF);
const Color kPurple = Color(0xFFA855F7);
const Color kGood = Color(0xFF34D399);
const Color kWarn = Color(0xFFFFB38A);
const Color kBad = Color(0xFFFF6B81);
const Color kLine = Color(0xFF1D3E86);

/// Full-screen glowing blue night background, drawn once behind every screen.
class GlowBackground extends StatelessWidget {
  final Widget child;
  const GlowBackground({super.key, required this.child});

  static Widget _glow(Alignment a, double r, Color c) => Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: a, radius: r, colors: [c, c.withValues(alpha: 0)], stops: const [0, 1]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF01030E), Color(0xFF030B2A), Color(0xFF01040F)],
            ),
          ),
        ),
      ),
      _glow(const Alignment(-0.9, -0.55), 0.9, const Color(0x552158FF)),
      _glow(const Alignment(0.95, 0.15), 0.8, const Color(0x44215BD6)),
      _glow(const Alignment(-0.2, 0.95), 0.9, const Color(0x55275CE8)),
      _glow(const Alignment(0.1, 0.55), 0.35, const Color(0x336FA8FF)),
      const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Sparkles()))),
      Positioned.fill(child: child),
    ]);
  }
}

class _Sparkles extends CustomPainter {
  const _Sparkles();
  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(7);
    final p = Paint();
    for (var i = 0; i < 70; i++) {
      final o = Offset(r.nextDouble() * size.width, r.nextDouble() * size.height);
      final big = r.nextDouble() < 0.15;
      final a = 0.25 + r.nextDouble() * 0.6;
      p
        ..color = const Color(0xFFBFDBFF).withValues(alpha: a)
        ..maskFilter = big ? const MaskFilter.blur(BlurStyle.normal, 2.5) : null;
      canvas.drawCircle(o, big ? 2.2 : 0.9 + r.nextDouble() * 0.8, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

const LinearGradient kButtonGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF7CC8FF), Color(0xFF2F86E6), Color(0xFF1D5FB8)],
);

/// Glossy 3D button with a neon blue frame and a purple glow.
class GlowButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool expand;
  const GlowButton({super.key, required this.label, this.icon, this.onTap, this.expand = true});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Container(
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          gradient: kButtonGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kNeon, width: 2),
          boxShadow: [
            BoxShadow(color: kPurple.withValues(alpha: 0.55), blurRadius: 18),
            const BoxShadow(color: Color(0xFF173F80), offset: Offset(0, 4)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, color: Colors.white), const SizedBox(width: 8)],
                  Flexible(
                    child: Text(label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round glowing icon button (listen, slow, mic).
class RoundGlow extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback? onTap;
  final bool active;
  final String tooltip;
  const RoundGlow({super.key, required this.icon, required this.tooltip, this.size = 56, this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    final c1 = active ? const Color(0xFFFFB3BF) : const Color(0xFFC9E9FF);
    final c2 = active ? kBad : kBlue;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: const Alignment(-0.3, -0.4), colors: [c1, c2, const Color(0xFF1D5FB8)]),
            border: Border.all(color: kNeon, width: 2.5),
            boxShadow: [BoxShadow(color: (active ? kBad : kPurple).withValues(alpha: 0.6), blurRadius: active ? 30 : 20)],
          ),
          child: Icon(icon, color: Colors.white, size: size * 0.45),
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: kBlue.withValues(alpha: 0.18), blurRadius: 18)],
      ),
      child: Material(
        color: color ?? kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: kLine)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class ProgressBar extends StatelessWidget {
  final double value;
  const ProgressBar(this.value, {super.key});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1).toDouble(),
        minHeight: 8,
        backgroundColor: kCard2,
        valueColor: const AlwaysStoppedAnimation(kBlue),
      ),
    );
  }
}

Widget enText(String s, {double size = 18, FontWeight weight = FontWeight.w600, Color color = kInk, TextAlign align = TextAlign.center}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: Text(s, textAlign: align, style: TextStyle(fontSize: size, fontWeight: weight, color: color)),
    );

// ---------------------------------------------------------------- speech out (text to speech)

class Voice {
  static final FlutterTts _tts = FlutterTts();
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    } catch (_) {}
  }

  static Future<void> say(String text, {bool slow = false}) async {
    await _init();
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.3 : 0.45);
      await _tts.speak(text);
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

// ---------------------------------------------------------------- speech in (recognition + scoring)

class Heard {
  final String text;
  final double confidence;
  Heard(this.text, this.confidence);
}

class Ear {
  static final SpeechToText _stt = SpeechToText();
  static bool _ready = false;
  static String lastError = '';
  static void Function(String) _onStatus = (_) {};

  static Future<bool> init() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize(
        onError: (SpeechRecognitionError e) => lastError = e.errorMsg,
        onStatus: (String s) => _onStatus(s),
      );
    } catch (e) {
      lastError = e.toString();
      _ready = false;
    }
    return _ready;
  }

  /// Listens once and returns what was heard (best first). Empty list = nothing heard.
  static Future<List<Heard>> listenOnce({Duration listenFor = const Duration(seconds: 6), Duration pauseFor = const Duration(seconds: 2)}) async {
    if (!await init()) return [];
    final done = Completer<List<Heard>>();
    List<Heard> last = [];
    lastError = '';
    void finish() {
      if (!done.isCompleted) done.complete(last);
    }

    _onStatus = (s) {
      if (s == 'done' || s == 'notListening') {
        Timer(const Duration(milliseconds: 600), finish);
      }
    };
    try {
      await _stt.listen(
        localeId: 'en_US',
        listenFor: listenFor,
        pauseFor: pauseFor,
        listenOptions: SpeechListenOptions(partialResults: false, cancelOnError: true, listenMode: ListenMode.confirmation),
        onResult: (SpeechRecognitionResult r) {
          last = r.alternates.map((a) => Heard(a.recognizedWords, a.confidence)).toList();
          if (last.isEmpty && r.recognizedWords.isNotEmpty) last = [Heard(r.recognizedWords, -1)];
          if (r.finalResult) finish();
        },
      );
    } catch (e) {
      lastError = e.toString();
      finish();
    }
    // Safety net: stop waiting a little after the listen window.
    Timer(listenFor + const Duration(seconds: 3), () async {
      try {
        await _stt.stop();
      } catch (_) {}
      finish();
    });
    return done.future;
  }

  static Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }

  static String _clean(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '').trim();

  static int _lev(String a, String b) {
    final m = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      var prev = m[0];
      m[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final t = m[j];
        m[j] = min(min(m[j] + 1, m[j - 1] + 1), prev + (a[i - 1] == b[j - 1] ? 0 : 1));
        prev = t;
      }
    }
    return m[b.length];
  }

  static double _sim(String a, String b) => 1 - _lev(a, b) / max(max(a.length, b.length), 1);

  /// 0..100 score for how close the heard alternatives are to [target].
  static int score(List<Heard> heard, String target) {
    final t = _clean(target);
    double best = 0;
    for (var k = 0; k < heard.length; k++) {
      final h = _clean(heard[k].text);
      if (h.isEmpty) continue;
      var s = _sim(h, t);
      for (final part in h.split(' ')) {
        s = max(s, _sim(part, t));
      }
      s = max(s, _sim(h.replaceAll(' ', ''), t.replaceAll(' ', '')));
      double v;
      if (s >= 0.999) {
        final c = heard[k].confidence;
        v = k == 0 ? (c > 0 ? 75.0 + 25.0 * c : 92.0) : 70.0 - k * 3;
      } else {
        v = s * (k == 0 ? 65 : 50);
      }
      best = max(best, v);
    }
    return min(100, max(0, best.round()));
  }
}

// ---------------------------------------------------------------- shared dialogs

Future<void> openUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

Future<void> maybeAskForRating(BuildContext context, String title) async {
  if (Progress.rated) return;
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: kCard,
      title: Text(title, textAlign: TextAlign.center, style: const TextStyle(color: kInk, fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: const [
        Text('★★★★★', style: TextStyle(fontSize: 34, color: Color(0xFFFFC94A), letterSpacing: 4)),
        SizedBox(height: 8),
        Text('قيّمنا في جوجل إذا أعجبك التطبيق', textAlign: TextAlign.center, style: TextStyle(color: kInk, fontSize: 16)),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('لاحقًا', style: TextStyle(color: kMute))),
        GlowButton(
          label: 'قيّمنا',
          expand: false,
          onTap: () async {
            Navigator.pop(c);
            await Progress.setRated();
            await openUrl(kPlayUrl);
          },
        ),
      ],
    ),
  );
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg, textAlign: TextAlign.center), backgroundColor: kCard2, behavior: SnackBarBehavior.floating));
}

PreferredSizeWidget appBar(String title, {List<Widget>? actions}) => AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      foregroundColor: kInk,
      elevation: 0,
      centerTitle: true,
      actions: actions,
    );
