# Grammar level 1 content. Run: python3 tools/content/grammar_a1.py
# Each lesson: title, intro, points (explanation blocks), examples [en, ar], exercises.
# Exercise kinds: mcq {q, options, answer}  |  order {ar, answer}  (arrange the words)
import json, pathlib

L = []

def lesson(id, title, intro, points, examples, ex):
    L.append({"id": id, "title": title, "intro": intro, "points": points,
              "examples": examples, "exercises": ex})

def mcq(q, options, answer):
    return {"kind": "mcq", "q": q, "options": options, "answer": answer}

def order(ar, answer):
    return {"kind": "order", "ar": ar, "answer": answer}

lesson("g1_sentence", "تكوين الجملة الإنجليزية",
 "الجملة الإنجليزية البسيطة ليها ترتيب ثابت: الفاعل الأول، بعده الفعل، وبعده باقي الكلام.",
 ["الفاعل (Subject): الشخص أو الشيء اللي بيعمل الفعل، زي I أو Ali أو The cat.",
  "الفعل (Verb): الحدث نفسه، زي eat أو play أو read.",
  "المفعول أو التكملة (Object): الحاجة اللي وقع عليها الفعل، زي an apple.",
  "في العربي ممكن نبدأ بالفعل (يأكل علي تفاحة)، لكن في الإنجليزي لازم الفاعل الأول: Ali eats an apple."],
 [["I eat bread.", "أنا آكل خبزًا."], ["Sara reads a book.", "سارة تقرأ كتابًا."], ["We play football.", "نحن نلعب كرة القدم."]],
 [mcq("أنهي جملة ترتيبها صح؟", ["Eat I bread.", "I eat bread.", "Bread I eat."], 1),
  mcq("في جملة: Omar drinks milk — مين الفاعل؟", ["Omar", "drinks", "milk"], 0),
  mcq("في جملة: The boy kicks the ball — إيه الفعل؟", ["boy", "kicks", "ball"], 1),
  order("أنا أحب الشاي.", "I like tea"),
  order("هي تكتب رسالة.", "She writes a letter")])

lesson("g1_noun", "الاسم والمفرد والجمع",
 "الاسم (Noun) هو اسم شخص أو مكان أو حاجة: teacher, school, apple.",
 ["الجمع في الغالب بنزوّد s في الآخر: book ← books.",
  "لو الكلمة بتخلص بـ s أو sh أو ch أو x بنزوّد es: bus ← buses، box ← boxes.",
  "لو بتخلص بحرف ساكن + y بنشيل y ونحط ies: baby ← babies.",
  "فيه كلمات جمعها مختلف خالص وبتتحفظ: man ← men، woman ← women، child ← children، foot ← feet."],
 [["one cat → two cats", "قطة واحدة ← قطتان"], ["one bus → three buses", "أتوبيس ← ثلاث أتوبيسات"], ["one child → many children", "طفل ← أطفال كثيرون"]],
 [mcq("جمع كلمة book هو:", ["bookes", "books", "bookies"], 1),
  mcq("جمع كلمة box هو:", ["boxs", "boxes", "boxies"], 1),
  mcq("جمع كلمة baby هو:", ["babys", "babies", "babyes"], 1),
  mcq("جمع كلمة man هو:", ["mans", "men", "mens"], 1),
  mcq("جمع كلمة foot هو:", ["foots", "feet", "feets"], 1)])

lesson("g1_article_a", "أداة النكرة a و an",
 "بنستخدم a أو an قبل الاسم المفرد لما نقصد أي واحد منه (زي التنوين في العربي: كتابٌ).",
 ["a قبل الكلمة اللي بتبدأ بصوت ساكن: a cat، a book، a house.",
  "an قبل الكلمة اللي بتبدأ بصوت متحرك (a, e, i, o, u): an apple، an egg، an orange.",
  "المهم الصوت مش الحرف: an hour (لأن h مش بتتنطق)، a university (لأنها بتتنطق يو).",
  "مش بنستخدم a أو an مع الجمع: books مش a books."],
 [["I have a pen.", "معي قلم."], ["She eats an apple.", "هي تأكل تفاحة."], ["Wait an hour.", "انتظر ساعة."]],
 [mcq("___ egg", ["a", "an"], 1),
  mcq("___ dog", ["a", "an"], 0),
  mcq("___ orange", ["a", "an"], 1),
  mcq("___ hour", ["a", "an"], 1),
  mcq("I have ___ car.", ["a", "an"], 0)])

lesson("g1_article_the", "أداة المعرفة the",
 "the زي «ال» في العربي: بنستخدمها لما نتكلم عن حاجة معروفة أو اتذكرت قبل كده.",
 ["I see a cat. The cat is black. (أول مرة a، وبعدها the لأنها بقت معروفة)",
  "مع الحاجات اللي مفيش منها غير واحد: the sun، the sky، the moon.",
  "the بتنفع مع المفرد والجمع: the book، the books.",
  "مش بنستخدمها مع أسماء الأشخاص وأغلب أسماء البلاد: Ali، Egypt (مش the Ali)."],
 [["Open the door, please.", "افتح الباب من فضلك."], ["The sun is hot.", "الشمس حارة."], ["I have a dog. The dog is small.", "عندي كلب. الكلب صغير."]],
 [mcq("___ sun is very hot.", ["A", "The", "An"], 1),
  mcq("I bought a pen. ___ pen is blue.", ["A", "The", "An"], 1),
  mcq("Look at ___ sky!", ["a", "the", "an"], 1),
  mcq("___ Ali is my friend.", ["The", "(لا شيء)", "A"], 1)])

lesson("g1_pronouns", "الضمائر: I, you, he, she, it, we, they",
 "الضمائر بنستخدمها مكان الاسم علشان منكررهوش.",
 ["I = أنا ، you = أنت / أنتِ / أنتم ، he = هو (للمذكر) ، she = هي (للمؤنث).",
  "it = للحاجات والحيوانات (هو / هي لغير العاقل): The cat → it.",
  "we = نحن ، they = هم / هن (للجمع، ناس أو حاجات).",
  "I دايمًا بتتكتب بحرف كبير في أي مكان في الجملة."],
 [["Ali is my brother. He is ten.", "علي أخي. هو عمره عشر سنين."], ["Mona is a doctor. She is kind.", "منى طبيبة. هي لطيفة."], ["The books are new. They are on the table.", "الكتب جديدة. هي على الطاولة."]],
 [mcq("My mother is a teacher. ___ is nice.", ["He", "She", "It"], 1),
  mcq("The car is red. ___ is fast.", ["He", "She", "It"], 2),
  mcq("Ahmed and I are friends. ___ play together.", ["They", "We", "You"], 1),
  mcq("The boys are at school. ___ are students.", ["We", "They", "He"], 1),
  mcq("Omar is my father. ___ is a driver.", ["He", "She", "It"], 0)])

lesson("g1_be", "فعل الكينونة: am / is / are",
 "في العربي بنقول «أنا طالب» من غير فعل. في الإنجليزي لازم فعل be في النص: I am a student.",
 ["I ← am : I am happy.",
  "he / she / it أو اسم مفرد ← is : She is a nurse. The cat is small.",
  "you / we / they أو اسم جمع ← are : We are friends. The apples are red.",
  "في الكلام بنختصر: I'm ، he's ، she's ، it's ، we're ، they're ، you're."],
 [["I am tired.", "أنا تعبان."], ["The weather is cold.", "الجو بارد."], ["They are at home.", "هم في البيت."]],
 [mcq("I ___ a student.", ["am", "is", "are"], 0),
  mcq("My sister ___ a doctor.", ["am", "is", "are"], 1),
  mcq("We ___ happy.", ["am", "is", "are"], 2),
  mcq("The dogs ___ big.", ["is", "are", "am"], 1),
  mcq("It ___ hot today.", ["is", "are", "am"], 0)])

lesson("g1_be_neg_q", "النفي والسؤال مع am / is / are",
 "النفي: بنحط not بعد am / is / are. السؤال: بنقدّم am / is / are على الفاعل.",
 ["النفي: I am not sad. She is not (isn't) here. They are not (aren't) at school.",
  "السؤال: Are you a teacher? Is he your brother? Is it cold?",
  "الإجابة المختصرة: Yes, I am. / No, I'm not. — Yes, he is. / No, he isn't."],
 [["He isn't at home.", "هو مش في البيت."], ["Are you hungry?", "أنت جعان؟"], ["Is the shop open? Yes, it is.", "المحل مفتوح؟ أيوه."]],
 [mcq("She ___ a teacher. (نفي)", ["is not", "not is", "are not"], 0),
  mcq("___ you ready?", ["Is", "Are", "Am"], 1),
  mcq("___ he your friend?", ["Is", "Are", "Am"], 0),
  mcq("Is it cold? — Yes, ___", ["it is", "it are", "is it"], 0),
  order("هل هم طلاب؟", "Are they students")])

lesson("g1_present", "المضارع البسيط (الحاجات المتكررة والعادات)",
 "بنستخدمه للعادات والحقائق: I drink tea every morning.",
 ["مع I / you / we / they الفعل زي ما هو: I play ، they read.",
  "مع he / she / it بنزوّد s للفعل: he plays ، she reads ، it rains.",
  "بنزوّد es لو الفعل بيخلص بـ o أو sh أو ch أو s أو x: go ← goes، watch ← watches، wash ← washes.",
  "have مع he / she / it تبقى has: She has a cat."],
 [["I walk to school.", "أنا أمشي للمدرسة."], ["He drinks coffee every day.", "هو يشرب قهوة كل يوم."], ["She goes to work by bus.", "هي تذهب للشغل بالأتوبيس."]],
 [mcq("She ___ English every day.", ["speak", "speaks", "speakes"], 1),
  mcq("They ___ football.", ["play", "plays", "playes"], 0),
  mcq("He ___ to school at seven.", ["go", "gos", "goes"], 2),
  mcq("My father ___ the car.", ["wash", "washs", "washes"], 2),
  mcq("Mona ___ two brothers.", ["have", "has", "haves"], 1)])

lesson("g1_present_neg", "النفي والسؤال في المضارع البسيط: do / does",
 "علشان ننفي أو نسأل في المضارع البسيط بنستخدم do أو does.",
 ["النفي: I / you / we / they ← don't + الفعل: I don't like milk.",
  "he / she / it ← doesn't + الفعل من غير s: He doesn't like milk (مش likes).",
  "السؤال: Do you speak English? Does she work here?",
  "الإجابة: Yes, I do. / No, I don't. — Yes, she does. / No, she doesn't."],
 [["I don't eat meat.", "أنا مش باكل لحمة."], ["Does he play football?", "هو بيلعب كورة؟"], ["She doesn't drink coffee.", "هي مش بتشرب قهوة."]],
 [mcq("I ___ like fish.", ["don't", "doesn't", "not"], 0),
  mcq("He ___ play tennis.", ["don't", "doesn't", "isn't"], 1),
  mcq("___ you live in Cairo?", ["Do", "Does", "Are"], 0),
  mcq("Does she ___ here?", ["works", "work", "working"], 1),
  order("هل تحب القهوة؟", "Do you like coffee")])

lesson("g1_adjectives", "الصفة (Adjective)",
 "الصفة بتوصف الاسم: big, small, happy, red.",
 ["في الإنجليزي الصفة قبل الاسم (عكس العربي): a big house = بيت كبير.",
  "الصفة مش بتتغير مع الجمع: a red car ← two red cars (مش reds).",
  "ممكن تيجي الصفة بعد am / is / are: The house is big."],
 [["a beautiful garden", "حديقة جميلة"], ["The tea is hot.", "الشاي سخن."], ["I have a new phone.", "معي تليفون جديد."]],
 [mcq("بيت صغير =", ["a house small", "a small house", "a smalls house"], 1),
  mcq("They are ___ cars.", ["fasts", "fast", "a fast"], 1),
  mcq("The weather is ___.", ["cold", "colds", "a cold"], 0),
  order("هي بنت سعيدة.", "She is a happy girl")])

lesson("g1_this_that", "this / that / these / those",
 "كلمات الإشارة بتفرق بين القريب والبعيد، والمفرد والجمع.",
 ["this = هذا / هذه (قريب، مفرد): This is my bag.",
  "that = ذلك / تلك (بعيد، مفرد): That is a mosque.",
  "these = هؤلاء / هذه (قريب، جمع): These are my shoes.",
  "those = أولئك / تلك (بعيد، جمع): Those are birds."],
 [["This book is easy.", "الكتاب ده سهل."], ["That car is fast.", "العربية دي (اللي بعيد) سريعة."], ["These apples are red.", "التفاح ده أحمر."]],
 [mcq("___ is my pen. (قريب، مفرد)", ["This", "These", "Those"], 0),
  mcq("___ are my friends. (قريب، جمع)", ["This", "That", "These"], 2),
  mcq("Look at ___ birds in the sky! (بعيد، جمع)", ["this", "those", "that"], 1),
  mcq("___ house over there is big. (بعيد، مفرد)", ["That", "These", "This"], 0)])

lesson("g1_have", "have / has (الملكية)",
 "بنستخدم have و has علشان نقول «عندي / معي».",
 ["I / you / we / they ← have: I have a brother.",
  "he / she / it ← has: She has a cat. The house has two doors.",
  "النفي: I don't have a car. He doesn't have a phone. (بعد doesn't نرجع have)"],
 [["We have a big family.", "عندنا عيلة كبيرة."], ["He has black hair.", "شعره أسود."], ["I don't have money.", "معيش فلوس."]],
 [mcq("I ___ two sisters.", ["have", "has"], 0),
  mcq("My father ___ a new car.", ["have", "has"], 1),
  mcq("The cat ___ green eyes.", ["have", "has"], 1),
  mcq("She doesn't ___ a computer.", ["has", "have"], 1)])

lesson("g1_prepositions", "حروف المكان: in / on / under / next to",
 "بنستخدمها علشان نقول الحاجة فين.",
 ["in = في (جوّه): The milk is in the kitchen.",
  "on = على (فوق وملامس): The book is on the table.",
  "under = تحت: The cat is under the bed.",
  "next to = جنب: The bank is next to the hospital."],
 [["The key is in my bag.", "المفتاح في شنطتي."], ["The cup is on the table.", "الكوباية على الطرابيزة."], ["The shoes are under the chair.", "الجزمة تحت الكرسي."]],
 [mcq("The phone is ___ the table. (فوقها)", ["in", "on", "under"], 1),
  mcq("The dog is ___ the bed. (تحته)", ["on", "in", "under"], 2),
  mcq("The money is ___ the bag. (جوّه)", ["in", "on", "next to"], 0),
  mcq("The park is ___ the school. (جنبها)", ["under", "next to", "in"], 1)])

lesson("g1_questions", "كلمات السؤال: what, where, when, who, why, how",
 "كلمة السؤال بتيجي في أول الجملة، وبعدها is / are أو do / does.",
 ["What = إيه / ماذا: What is your name?",
  "Where = فين / أين: Where is the bank?",
  "When = إمتى / متى: When is the test?",
  "Who = مين / من: Who is she?  —  Why = ليه / لماذا: Why are you sad?  —  How = إزاي / كيف: How are you?"],
 [["What is this?", "إيه ده؟"], ["Where do you live?", "ساكن فين؟"], ["How old are you?", "عندك كام سنة؟"]],
 [mcq("___ is your name? — My name is Ali.", ["Where", "What", "Who"], 1),
  mcq("___ is the hospital? — It's next to the bank.", ["Where", "When", "Why"], 0),
  mcq("___ is that man? — He is my uncle.", ["What", "Who", "How"], 1),
  mcq("___ are you? — I'm fine, thank you.", ["How", "What", "Where"], 0),
  mcq("___ is the party? — On Friday.", ["Who", "When", "Why"], 1)])

out = pathlib.Path(__file__).resolve().parents[2] / "assets/content/grammar_a1.json"
out.write_text(json.dumps({"level": 1, "title": "الجرامر – المستوى الأول", "lessons": L}, ensure_ascii=False, indent=1))
print(len(L), "lessons", sum(len(x["exercises"]) for x in L), "exercises ->", out)
