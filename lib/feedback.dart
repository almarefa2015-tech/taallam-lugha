import 'dart:math';

/// What went wrong in one try: which letters of the word to mark, and a tip in Arabic.
class PronFeedback {
  final Set<int> marks; // indices in the target word
  final String tip;
  final String sound; // short label of the sound, e.g. "/v/"
  const PronFeedback(this.marks, this.tip, this.sound);
  static const none = PronFeedback({}, '', '');
}

class _Rule {
  final RegExp re;
  final String sound;
  final String tip;
  const _Rule(this.re, this.sound, this.tip);
}

/// Sounds Arabic speakers usually find hard, matched by spelling.
final List<_Rule> _rules = [
  _Rule(RegExp(r'th'), '/θ/', 'صوت th: طلّع طرف لسانك شوية بين سنانك وانفخ هوا، مش «س» ولا «ت».'),
  _Rule(RegExp(r'p'), '/p/', 'صوت p مش b: اقفل شفايفك وافتحهم بنفَس قوي من غير ما صوتك يهزّ، زي النفخ.'),
  _Rule(RegExp(r'v'), '/v/', 'صوت v مش f ولا «ف»: حط سنانك اللي فوق على شفّتك التحتانية وهزّ صوتك.'),
  _Rule(RegExp(r'ch|tch'), '/tʃ/', 'ch بتتنطق «تش» مع بعض، مش «ش» بس.'),
  _Rule(RegExp(r'^h|[^cstwgp]h'), '/h/', 'متنساش صوت h: نفَس خفيف من الزور زي «هـ» الخفيفة.'),
  _Rule(RegExp(r'^(kn|wr)'), 'silent', 'الحرف الأول هنا مش بيتنطق، ابدأ من الحرف اللي بعده.'),
  _Rule(RegExp(r'^(str|spr|scr|st|sp|sk|sc|sl|sm|sn|sw)'), '/s/', 'متقولش «إ» قبل الـ s: ابدأ بالـ s على طول، «ستوب» مش «إستوب».'),
  _Rule(RegExp(r'^(pl|bl|cl|fl|gl|pr|br|cr|dr|fr|gr|tr)'), 'cluster', 'الحرفين الأولانيين بيتنطقوا مع بعض من غير حرف متحرك بينهم.'),
  _Rule(RegExp(r'ng$'), '/ŋ/', 'ng في الآخر صوت واحد من الأنف، من غير ما تنطق g في الآخر.'),
  _Rule(RegExp(r'(ee|ea)'), '/iː/', 'الصوت ده «إي» طويلة: مدّ الصوت وابتسم شوية.'),
  _Rule(RegExp(r'oo'), '/uː/', 'الصوت ده «أو» طويلة: دوّر شفايفك ومدّ الصوت.'),
  _Rule(RegExp(r'w'), '/w/', 'w زي «و» سريعة وشفايفك مدوّرة، مش v.'),
  _Rule(RegExp(r'r'), '/r/', 'r الإنجليزي ناعم: لسانك ميلمسش سقف بُقك ومن غير ترعيش.'),
  _Rule(RegExp(r'[^aeiou]e$'), 'silent e', 'الـ e اللي في آخر الكلمة مش بتتنطق.'),
  _Rule(RegExp(r'o'), '/oʊ/ /ɑ/', 'ركّز في صوت الـ o: اسمعه ببطء من المعلّمة وقلّد شكل بُقها.'),
  _Rule(RegExp(r'a'), '/æ/', 'ركّز في صوت الـ a: افتح بُقك أكتر وقلّد المعلّمة.'),
];

String _clean(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '').trim();

/// Indices of [t] that the recogniser did not hear as written (Levenshtein alignment).
Set<int> _wrongLetters(String heard, String t) {
  final h = heard;
  final n = t.length, m = h.length;
  final d = List.generate(n + 1, (i) => List<int>.filled(m + 1, 0));
  for (var i = 0; i <= n; i++) {
    d[i][0] = i;
  }
  for (var j = 0; j <= m; j++) {
    d[0][j] = j;
  }
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      d[i][j] = min(min(d[i - 1][j] + 1, d[i][j - 1] + 1), d[i - 1][j - 1] + (t[i - 1] == h[j - 1] ? 0 : 1));
    }
  }
  final out = <int>{};
  var i = n, j = m;
  while (i > 0 || j > 0) {
    if (i > 0 && j > 0 && d[i][j] == d[i - 1][j - 1] + (t[i - 1] == h[j - 1] ? 0 : 1)) {
      if (t[i - 1] != h[j - 1]) out.add(i - 1);
      i--;
      j--;
    } else if (i > 0 && d[i][j] == d[i - 1][j] + 1) {
      out.add(i - 1); // letter missing
      i--;
    } else {
      if (i > 0) out.add(i - 1); // something extra next to it
      j--;
    }
  }
  return out;
}

/// Builds the feedback shown under the word after a try.
PronFeedback analyse(String target, List<String> heard, int score) {
  if (score >= 80) return PronFeedback.none;
  final t = target.toLowerCase();
  final tc = _clean(target);
  if (tc.isEmpty) return PronFeedback.none;

  // Closest thing the recogniser heard.
  String best = '';
  var bestD = 1 << 30;
  for (final alt in heard) {
    final a = _clean(alt);
    for (final part in [a, ...a.split(' '), a.replaceAll(' ', '')]) {
      if (part.isEmpty) continue;
      final dd = _wrongLetters(part, tc).length;
      if (dd < bestD) {
        bestD = dd;
        best = part;
      }
    }
  }

  Set<int> wrong = {};
  if (best.isNotEmpty && bestD < tc.length) wrong = _wrongLetters(best, tc);

  // Map indices of the cleaned word back to the shown word (same unless it has spaces or symbols).
  if (t != tc) wrong = {};

  for (final r in _rules) {
    for (final mt in r.re.allMatches(t)) {
      final span = {for (var k = mt.start; k < mt.end; k++) k};
      // A matching hard sound right where the error is: use its tip.
      if (wrong.isEmpty || span.any(wrong.contains)) {
        return PronFeedback(wrong.isEmpty ? span : span.union(wrong.where((k) => (k - mt.start).abs() <= 2).toSet()), r.tip, r.sound);
      }
    }
  }
  if (wrong.isNotEmpty) {
    return PronFeedback(wrong, 'الحروف اللي باللون الأحمر ماتنطقتش صح. اسمع الكلمة ببطء وركّز عليها.', '');
  }
  return const PronFeedback({}, 'اسمع الكلمة ببطء من المعلّمة وقولها تاني بصوت واضح.', '');
}
