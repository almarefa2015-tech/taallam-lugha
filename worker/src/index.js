// Conversation partner for the «تعلم لغة» app.
// The app sends the chat so far; we answer as a friendly English tutor and
// add a short correction in Egyptian Arabic for the learner's last message.

const APP_ID = "com.khaled.taallam_lugha";
const DEFAULT_MODEL = "@cf/meta/llama-3.1-8b-instruct-fast";
// Better at Arabic explanations; only writes one short line.
const CORRECTOR_MODEL = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";

const SCENARIOS = {
  free: "a friendly everyday chat about the learner's day, hobbies and family",
  restaurant: "the learner is a customer ordering food at a restaurant; you are the waiter",
  airport: "the learner is checking in at an airport; you are the airline staff member",
  shop: "the learner is buying clothes in a shop; you are the shop assistant",
  interview: "a simple job interview; you are the interviewer",
  friend: "meeting a new friend for the first time; you are the new friend",
  directions: "the learner asks for directions in a new city; you are a helpful local",
};

function systemPrompt(scenario, level) {
  const s = SCENARIOS[scenario] || SCENARIOS.free;
  return `You are Nour, a kind English conversation partner inside a language-learning app for Arabic speakers (teenagers and adults).
Role-play: ${s}.
Learner level: ${level || "A1"} (beginner). Use very simple, common words and short sentences.
Rules:
- Reply in English only, at most 2 short sentences, and end with one easy question so the chat continues.
- Stay in the role-play. Keep everything friendly and suitable for teenagers: no romance, no adult, violent or political topics. If the learner asks for such things, politely change the topic back to the role-play.
- Never ask for personal data like phone numbers, addresses or passwords.`;
}

const CORRECTOR = `You are a strict English teacher for Arabic-speaking beginners.
You get ONE sentence written or spoken by a learner. Check grammar, verb forms, plurals, articles and word choice. Ignore capital letters and punctuation.
If it is fully correct, answer exactly: OK
If not, answer in ONE line: the corrected sentence, then " — ", then a very short explanation in Egyptian Arabic (Arabic letters).
Examples:\n"I wants a pizza" -> I want a pizza — مع I بنقول want من غير s.\n"yesterday I go to school" -> Yesterday I went to school — مع yesterday بنستخدم الماضي went.\n"I would like a burger, please" -> OK`;

function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "GET" && url.pathname === "/") return json({ ok: true });
    if (request.method !== "POST" || url.pathname !== "/chat") return json({ error: "not found" }, 404);
    // Only our Android app calls this (a simple check, the real protection is the rate limit).
    if (request.headers.get("x-app") !== APP_ID) return json({ error: "forbidden" }, 403);

    const device = (request.headers.get("x-device") || "").slice(0, 64);
    const ip = request.headers.get("cf-connecting-ip") || "";
    if (env.LIMITER) {
      const { success } = await env.LIMITER.limit({ key: device || ip });
      if (!success) return json({ error: "slow down" }, 429);
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return json({ error: "bad json" }, 400);
    }
    const history = Array.isArray(body.messages) ? body.messages.slice(-12) : [];
    const messages = [{ role: "system", content: systemPrompt(body.scenario, body.level) }];
    for (const m of history) {
      if (!m || typeof m.content !== "string") continue;
      const role = m.role === "assistant" ? "assistant" : "user";
      messages.push({ role, content: m.content.slice(0, 400) });
    }
    if (messages.length < 2) messages.push({ role: "user", content: "Hi!" });

    const last = [...messages].reverse().find((m) => m.role === "user");
    const model = env.MODEL || DEFAULT_MODEL;
    let reply = "", correction = "";
    try {
      const [a, b] = await Promise.all([
        env.AI.run(model, { messages, max_tokens: 120, temperature: 0.6 }),
        last && last.content !== "Hi!"
          ? env.AI.run(env.CORRECTOR_MODEL || CORRECTOR_MODEL, {
              messages: [
                { role: "system", content: CORRECTOR },
                { role: "user", content: last.content },
              ],
              max_tokens: 120,
              temperature: 0,
            })
          : Promise.resolve(null),
      ]);
      reply = String((a && (a.response ?? a.result?.response ?? a.choices?.[0]?.message?.content)) || "").trim();
      correction = String((b && (b.response ?? b.result?.response ?? b.choices?.[0]?.message?.content)) || "").trim();
    } catch (e) {
      return json({ error: "ai busy", detail: String(e && e.message || e).slice(0, 200) }, 503);
    }
    if (!reply) reply = "Sorry, can you say that again?";
    correction = correction.split("\n")[0].replace(/^["']|["']$/g, "").trim();
    if (/^ok\b/i.test(correction) || correction.length < 3) correction = "";
    // Same words as the learner wrote (only punctuation or capitals changed) = no real mistake.
    const norm = (t) => t.toLowerCase().replace(/[^a-z' ]/g, " ").replace(/\s+/g, " ").trim();
    if (correction && last && norm(correction.split("—")[0]) === norm(last.content)) correction = "";
    return json({ reply, correction });
  },
};
