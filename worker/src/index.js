// Conversation partner for the «تعلم لغة» app.
// The app sends the chat so far; we answer as a friendly English tutor and
// add a short correction in Egyptian Arabic for the learner's last message.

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
- Never ask for personal data like phone numbers, addresses or passwords.
After your reply write a line with exactly "###" and then judge ONLY the learner's last message:
- If it has an English mistake, write the corrected sentence, then " — " and a very short explanation in Egyptian Arabic.
- If it is correct, write only "OK".`;
}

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
    if (!env.APP_KEY || request.headers.get("x-app-key") !== env.APP_KEY) return json({ error: "forbidden" }, 403);

    const device = (request.headers.get("x-device") || "").slice(0, 64);
    const ip = request.headers.get("cf-connecting-ip") || "";
    const { success } = await env.LIMITER.limit({ key: device || ip });
    if (!success) return json({ error: "slow down" }, 429);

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

    let text = "";
    try {
      const out = await env.AI.run(env.MODEL, { messages, max_tokens: 220, temperature: 0.6 });
      text = (out && (out.response ?? out.result?.response)) || "";
    } catch (e) {
      return json({ error: "ai busy" }, 503);
    }

    const [replyPart, ...rest] = String(text).split("###");
    const reply = replyPart.trim() || "Sorry, can you say that again?";
    let correction = rest.join(" ").trim();
    if (/^ok\.?$/i.test(correction)) correction = "";
    return json({ reply, correction });
  },
};
