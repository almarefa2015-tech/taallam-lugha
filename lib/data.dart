import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------- models

class Word {
  final String en, ar, ipa, ex, file;
  Word({required this.en, required this.ar, required this.ipa, required this.ex, required this.file});
  factory Word.fromJson(Map<String, dynamic> j) => Word(
        en: j['en'] as String,
        ar: j['ar'] as String,
        ipa: (j['ipa'] ?? '') as String,
        ex: (j['ex'] ?? '') as String,
        file: j['file'] as String,
      );
  String get card => 'assets/cards/a1/$file.webp';
  String get video => 'assets/videos/a1/$file.mp4';
  String get thumb => 'assets/thumbs/a1/$file.webp'; // still of the teacher, shown when locked
}

class Lesson {
  final int index;
  final String title;
  final List<Word> words;
  Lesson(this.index, this.title, this.words);
}

class Exercise {
  final String kind; // mcq | order
  final String q;
  final List<String> options;
  final int answer;
  final String ar;
  final String answerText;
  Exercise({required this.kind, this.q = '', this.options = const [], this.answer = 0, this.ar = '', this.answerText = ''});
  factory Exercise.fromJson(Map<String, dynamic> j) {
    if (j['kind'] == 'order') {
      return Exercise(kind: 'order', ar: j['ar'] as String, answerText: j['answer'] as String);
    }
    return Exercise(
      kind: 'mcq',
      q: j['q'] as String,
      options: (j['options'] as List).map((e) => e.toString()).toList(),
      answer: j['answer'] as int,
    );
  }
}

class GrammarLesson {
  final String id, title, intro;
  final List<String> points;
  final List<List<String>> examples;
  final List<Exercise> exercises;
  GrammarLesson({required this.id, required this.title, required this.intro, required this.points, required this.examples, required this.exercises});
  factory GrammarLesson.fromJson(Map<String, dynamic> j) => GrammarLesson(
        id: j['id'] as String,
        title: j['title'] as String,
        intro: j['intro'] as String,
        points: (j['points'] as List).map((e) => e.toString()).toList(),
        examples: (j['examples'] as List).map((e) => (e as List).map((x) => x.toString()).toList()).toList(),
        exercises: (j['exercises'] as List).map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class PlacementQ {
  final String kind; // letters | gap
  final String level;
  final String word, shown, hint;
  final String q;
  final List<String> options;
  final int answer;
  PlacementQ({required this.kind, required this.level, this.word = '', this.shown = '', this.hint = '', this.q = '', this.options = const [], this.answer = 0});
  factory PlacementQ.fromJson(Map<String, dynamic> j) {
    if (j['kind'] == 'letters') {
      return PlacementQ(kind: 'letters', level: j['level'] as String, word: j['word'] as String, shown: j['shown'] as String, hint: j['hint'] as String);
    }
    return PlacementQ(
      kind: 'gap',
      level: j['level'] as String,
      q: j['q'] as String,
      options: (j['options'] as List).map((e) => e.toString()).toList(),
      answer: j['answer'] as int,
    );
  }
  /// Letters the learner has to type, in order.
  String get missing {
    final b = StringBuffer();
    for (var i = 0; i < word.length; i++) {
      if (shown[i] == '_') b.write(word[i]);
    }
    return b.toString();
  }
}

// ---------------------------------------------------------------- content

class Content {
  static List<Word> words = [];
  static List<Lesson> lessons = [];
  static List<GrammarLesson> grammar = [];
  static List<PlacementQ> placement = [];
  static final Map<String, Word> _byEn = {};

  static Future<void> load() async {
    final w = jsonDecode(await rootBundle.loadString('assets/content/a1_words.json')) as Map<String, dynamic>;
    words = (w['words'] as List).map((e) => Word.fromJson(e as Map<String, dynamic>)).toList();
    _byEn.clear();
    for (final x in words) {
      _byEn[x.en] = x;
    }
    final ls = w['lessons'] as List;
    lessons = [
      for (var i = 0; i < ls.length; i++)
        Lesson(
          i,
          (ls[i] as Map<String, dynamic>)['title'] as String,
          ((ls[i] as Map<String, dynamic>)['words'] as List).map((e) => _byEn[e.toString()]!).toList(),
        )
    ];
    final g = jsonDecode(await rootBundle.loadString('assets/content/grammar_a1.json')) as Map<String, dynamic>;
    grammar = (g['lessons'] as List).map((e) => GrammarLesson.fromJson(e as Map<String, dynamic>)).toList();
    final p = jsonDecode(await rootBundle.loadString('assets/content/placement.json')) as Map<String, dynamic>;
    placement = (p['questions'] as List).map((e) => PlacementQ.fromJson(e as Map<String, dynamic>)).toList();
  }
}

// ---------------------------------------------------------------- progress (saved on the device)

class Progress {
  static late SharedPreferences _p;
  static Map<String, int> scores = {}; // best pronunciation score per word
  static Map<String, int> lessonQuiz = {}; // best quiz % per lesson index
  static Set<String> grammarDone = {};
  static int levelTestBest = 0;
  static String placementLevel = '';
  static bool rated = false;
  static int xp = 0;
  // learner plan (asked on first launch)
  static bool onboarded = false;
  static String goal = ''; // why they learn
  static String selfLevel = ''; // level they picked
  static int dailyMinutes = 10;
  // daily habit
  static int streak = 0;
  static String lastDay = '';
  static int todayWords = 0;

  static int get dailyTarget => dailyMinutes; // about one word a minute
  static String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  static Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    scores = _decodeMap(_p.getString('scores'));
    lessonQuiz = _decodeMap(_p.getString('lessonQuiz'));
    grammarDone = (_p.getStringList('grammarDone') ?? []).toSet();
    levelTestBest = _p.getInt('levelTestBest') ?? 0;
    placementLevel = _p.getString('placementLevel') ?? '';
    rated = _p.getBool('rated') ?? false;
    xp = _p.getInt('xp') ?? 0;
    onboarded = _p.getBool('onboarded') ?? false;
    goal = _p.getString('goal') ?? '';
    selfLevel = _p.getString('selfLevel') ?? '';
    dailyMinutes = _p.getInt('dailyMinutes') ?? 10;
    streak = _p.getInt('streak') ?? 0;
    lastDay = _p.getString('lastDay') ?? '';
    todayWords = lastDay == _today ? (_p.getInt('todayWords') ?? 0) : 0;
    if (lastDay.isNotEmpty && lastDay != _today && lastDay != _yesterday) streak = 0;
  }

  static String get _yesterday {
    final n = DateTime.now().subtract(const Duration(days: 1));
    return '${n.year}-${n.month}-${n.day}';
  }

  static Future<void> savePlan({required String goal, required String level, required int minutes}) async {
    Progress.goal = goal;
    selfLevel = level;
    dailyMinutes = minutes;
    onboarded = true;
    await _p.setString('goal', goal);
    await _p.setString('selfLevel', level);
    await _p.setInt('dailyMinutes', minutes);
    await _p.setBool('onboarded', true);
  }

  /// Counts one practiced word for today's goal and keeps the day streak.
  static Future<void> _touch() async {
    final t = _today;
    if (lastDay != t) {
      streak = lastDay == _yesterday ? streak + 1 : 1;
      lastDay = t;
      todayWords = 0;
    }
    todayWords++;
    await _p.setInt('streak', streak);
    await _p.setString('lastDay', lastDay);
    await _p.setInt('todayWords', todayWords);
  }

  static Map<String, int> _decodeMap(String? s) {
    if (s == null || s.isEmpty) return {};
    try {
      return (jsonDecode(s) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveScore(String word, int score) async {
    final old = scores[word] ?? -1;
    if (score > old) scores[word] = score;
    if (score >= 80 && old < 80) xp += 10;
    await _touch();
    await _p.setString('scores', jsonEncode(scores));
    await _p.setInt('xp', xp);
  }

  static Future<void> saveLessonQuiz(int lesson, int percent) async {
    final k = '$lesson';
    if (percent > (lessonQuiz[k] ?? -1)) lessonQuiz[k] = percent;
    xp += 5;
    await _p.setString('lessonQuiz', jsonEncode(lessonQuiz));
    await _p.setInt('xp', xp);
  }

  static Future<void> markGrammar(String id) async {
    if (grammarDone.add(id)) xp += 15;
    await _p.setStringList('grammarDone', grammarDone.toList());
    await _p.setInt('xp', xp);
  }

  static Future<void> saveLevelTest(int percent) async {
    if (percent > levelTestBest) levelTestBest = percent;
    await _p.setInt('levelTestBest', levelTestBest);
  }

  static Future<void> savePlacement(String level) async {
    placementLevel = level;
    await _p.setString('placementLevel', level);
  }

  static Future<void> setRated() async {
    rated = true;
    await _p.setBool('rated', true);
  }

  static int lessonMastered(Lesson l) => l.words.where((w) => (scores[w.en] ?? 0) >= 80).length;
  static int get mastered => scores.values.where((v) => v >= 80).length;

  /// First lesson that still has words not said well yet.
  static int get nextLesson {
    final ls = Content.lessons;
    for (var i = 0; i < ls.length; i++) {
      if (lessonMastered(ls[i]) < ls[i].words.length) return i;
    }
    return 0;
  }
}
