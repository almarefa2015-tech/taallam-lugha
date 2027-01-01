import 'package:flutter/material.dart';

import 'data.dart';
import 'ui.dart';

const _levels = ['A1', 'A2', 'B1', 'B2'];
const _levelNames = {'A1': 'مبتدئ', 'A2': 'أساسي', 'B1': 'متوسط', 'B2': 'فوق المتوسط'};

class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});
  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  bool started = false, done = false;
  int i = 0;
  int? picked;
  bool? lettersOk;
  final _ctl = TextEditingController();
  final Map<String, int> _right = {}, _total = {};

  List<PlacementQ> get qs => Content.placement;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _record(bool ok) {
    final lv = qs[i].level;
    _total[lv] = (_total[lv] ?? 0) + 1;
    if (ok) _right[lv] = (_right[lv] ?? 0) + 1;
  }

  void _checkLetters() {
    final typed = _ctl.text.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    final ok = typed == qs[i].missing.toLowerCase();
    _record(ok);
    setState(() => lettersOk = ok);
  }

  Future<void> _next() async {
    if (i < qs.length - 1) {
      setState(() {
        i++;
        picked = null;
        lettersOk = null;
        _ctl.clear();
      });
      return;
    }
    await Progress.savePlacement(_result());
    if (['A2', 'B1', 'B2'].contains(Progress.placementLevel)) await Progress.setLevel('A2');
    setState(() => done = true);
  }

  /// Highest level where this and every lower level got at least 60%.
  String _result() {
    var got = '';
    for (final lv in _levels) {
      final t = _total[lv] ?? 0;
      if (t == 0) break;
      if ((_right[lv] ?? 0) / t >= 0.6) {
        got = lv;
      } else {
        break;
      }
    }
    return got.isEmpty ? 'مبتدئ تمامًا' : got;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar('اختبار تحديد المستوى'),
      body: SafeArea(child: !started ? _intro() : (done ? _summary() : _question())),
    );
  }

  Widget _intro() => ListView(padding: const EdgeInsets.all(20), children: [
        const SizedBox(height: 10),
        const Icon(Icons.quiz_rounded, size: 72, color: kNeon),
        const SizedBox(height: 12),
        const Text('اعرف مستواك في الإنجليزي', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Text(
          'الاختبار فيه ${qs.length} سؤال بيبدأوا سهلين ويصعبوا واحدة واحدة:\n• كلمات ناقصة حروف تكمّلها\n• جمل تختار الكلمة الناقصة فيها',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, height: 1.7, color: kMute),
        ),
        const SizedBox(height: 24),
        GlowButton(label: 'ابدأ الاختبار', icon: Icons.play_arrow_rounded, onTap: () => setState(() => started = true)),
      ]);

  Widget _question() {
    final q = qs[i];
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Text('${i + 1} / ${qs.length}', style: const TextStyle(color: kMute)),
        const SizedBox(width: 12),
        Expanded(child: ProgressBar((i + 1) / qs.length)),
      ]),
      const SizedBox(height: 20),
      if (q.kind == 'letters') ..._letters(q) else ..._gap(q),
      if (picked != null || lettersOk != null) ...[
        const SizedBox(height: 16),
        GlowButton(label: i == qs.length - 1 ? 'النتيجة' : 'التالي', onTap: _next),
      ],
    ]);
  }

  List<Widget> _letters(PlacementQ q) {
    // Show the word with the typed letters filling the blanks.
    final typed = _ctl.text.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    final b = StringBuffer();
    var t = 0;
    for (var k = 0; k < q.shown.length; k++) {
      if (q.shown[k] == '_') {
        b.write(t < typed.length ? typed[t] : '_');
        t++;
      } else {
        b.write(q.shown[k]);
      }
    }
    final miss = q.missing.length;
    return [
      Text('كمّل الحروف الناقصة ($miss ${miss == 1 ? 'حرف' : 'حروف'})', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text('المعنى: ${q.hint}', textAlign: TextAlign.center, style: const TextStyle(color: kMute, fontSize: 16)),
      const SizedBox(height: 18),
      Panel(child: enText(b.toString().split('').join(' '), size: 32, weight: FontWeight.w800,
          color: lettersOk == null ? kInk : (lettersOk! ? kGood : kBad))),
      const SizedBox(height: 16),
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: _ctl,
          enabled: lettersOk == null,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: miss,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, letterSpacing: 6),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (lettersOk == null) _checkLetters();
          },
          decoration: InputDecoration(
            hintText: 'اكتب الحروف هنا',
            counterText: '',
            filled: true,
            fillColor: kCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (lettersOk == null)
        GlowButton(label: 'تأكّد', onTap: typed.length == miss ? _checkLetters : null)
      else if (!lettersOk!)
        Text('الكلمة الصح: ${q.word}', textAlign: TextAlign.center, style: const TextStyle(color: kGood, fontSize: 18)),
    ];
  }

  List<Widget> _gap(PlacementQ q) => [
        const Text('اختار الكلمة اللي تكمّل الجملة', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Panel(child: enText(q.q, size: 22, weight: FontWeight.w700)),
        const SizedBox(height: 16),
        for (var k = 0; k < q.options.length; k++) ...[
          Material(
            color: picked == null ? kCard2 : (k == q.answer ? const Color(0xFF1F7A5C) : (k == picked ? const Color(0xFF8A2E3E) : kCard2)),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                if (picked != null) return;
                _record(k == q.answer);
                setState(() => picked = k);
              },
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 15), child: enText(q.options[k], size: 19, weight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ];

  Widget _summary() {
    final r = Progress.placementLevel;
    final name = _levelNames[r];
    final above = r == 'A2' || r == 'B1' || r == 'B2';
    return ListView(padding: const EdgeInsets.all(20), children: [
      const SizedBox(height: 16),
      const Text('مستواك التقريبي', textAlign: TextAlign.center, style: TextStyle(color: kMute, fontSize: 18)),
      const SizedBox(height: 8),
      Text(r, textAlign: TextAlign.center, style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: kNeon)),
      if (name != null) Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      for (final lv in _levels)
        if ((_total[lv] ?? 0) > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SizedBox(width: 40, child: enText(lv, size: 16)),
              const SizedBox(width: 10),
              Expanded(child: ProgressBar((_right[lv] ?? 0) / _total[lv]!)),
              const SizedBox(width: 10),
              Text('${_right[lv] ?? 0}/${_total[lv]}', style: const TextStyle(color: kMute)),
            ]),
          ),
      const SizedBox(height: 14),
      Text(
        above
            ? 'مستواك أعلى من A1 👏 فتحنا لك المستوى التاني A2: كلمات جديدة وجرامر الماضي والمستقبل والمقارنة.'
            : 'ابدأ من المستوى الأول A1: دروس النطق والجرامر هيبنوا لك أساس قوي.',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, height: 1.6),
      ),
      const SizedBox(height: 22),
      GlowButton(label: 'تمام', onTap: () => Navigator.pop(context)),
    ]);
  }
}
