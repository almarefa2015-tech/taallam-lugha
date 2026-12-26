# Placement test: complete missing letters + complete the sentence.
# Run: python3 tools/content/placement.py
# letters: {"kind":"letters","level","word","shown","hint"}  (shown uses _ for each missing letter)
# gap:     {"kind":"gap","level","q","options","answer"}
import json, pathlib

Q = []
def letters(level, word, shown, hint):
    assert len(word) == len(shown) and all(a == b or b == "_" for a, b in zip(word, shown)), word
    Q.append({"kind": "letters", "level": level, "word": word, "shown": shown, "hint": hint})
def gap(level, q, options, answer):
    Q.append({"kind": "gap", "level": level, "q": q, "options": options, "answer": answer})

# A1
letters("A1", "apple", "ap_le", "تفاحة")
letters("A1", "house", "h_u_e", "بيت")
letters("A1", "water", "wa_er", "ماء")
gap("A1", "I ___ a student.", ["am", "is", "are"], 0)
gap("A1", "She ___ two brothers.", ["have", "has", "having"], 1)
gap("A1", "The cat is ___ the table.", ["on", "at", "of"], 0)
# A2
letters("A2", "kitchen", "ki_c_en", "مطبخ")
letters("A2", "tomorrow", "tom_rr_w", "غدًا")
letters("A2", "weather", "we_th_r", "الطقس")
gap("A2", "Yesterday I ___ to the market.", ["go", "went", "gone"], 1)
gap("A2", "He is ___ than his brother.", ["tall", "taller", "tallest"], 1)
gap("A2", "Look! The children ___ in the garden.", ["play", "are playing", "plays"], 1)
# B1
letters("B1", "environment", "envir_nm_nt", "البيئة")
letters("B1", "comfortable", "comf_rt_ble", "مريح")
gap("B1", "I have lived here ___ 2015.", ["for", "since", "from"], 1)
gap("B1", "If it rains, we ___ at home.", ["stay", "will stay", "stayed"], 1)
gap("B1", "This book ___ by a famous writer.", ["wrote", "was written", "is writing"], 1)
# B2
letters("B2", "nevertheless", "nev_rth_less", "ومع ذلك")
letters("B2", "acknowledge", "ac_nowle_ge", "يعترف بـ")
gap("B2", "If I ___ more time, I would travel the world.", ["have", "had", "will have"], 1)
gap("B2", "She denied ___ the money.", ["to take", "taking", "take"], 1)
gap("B2", "By next year, they ___ the new bridge.", ["will finish", "will have finished", "finished"], 1)

out = pathlib.Path(__file__).resolve().parents[2] / "assets/content/placement.json"
out.write_text(json.dumps({"questions": Q}, ensure_ascii=False, indent=1))
print(len(Q), "questions ->", out)
