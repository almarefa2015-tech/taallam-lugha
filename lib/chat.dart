import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'monet.dart';
import 'data.dart';
import 'ui.dart';

/// Server that talks to the AI model (Cloudflare Worker in /worker). Empty = not live yet.
const String kChatUrl = 'https://taallam-chat.almarefa2015.workers.dev';
const int kChatDailyLimit = 30; // learner messages per day

class Scenario {
  final String id, emoji, title, sub, opener;
  const Scenario(this.id, this.emoji, this.title, this.sub, this.opener);
}

const scenarios = [
  Scenario('free', '💬', 'دردشة حرّة', 'اتكلم عن يومك وهواياتك', "Hi! I'm Nour. How are you today?"),
  Scenario('restaurant', '🍔', 'في المطعم', 'اطلب أكل من الجرسون', 'Hello! Welcome to our restaurant. What would you like to eat?'),
  Scenario('airport', '✈️', 'في المطار', 'اعمل تشيك إن لرحلتك', 'Good morning! Can I see your passport, please?'),
  Scenario('shop', '🛍️', 'في المحل', 'اشتري هدوم', 'Hi there! Can I help you find something?'),
  Scenario('friend', '🤝', 'صاحب جديد', 'عرّف نفسك لحد جديد', "Hi! I'm Nour. What's your name?"),
  Scenario('directions', '🗺️', 'اسأل عن مكان', 'اسأل حد في الشارع عن الطريق', 'Hello! You look lost. Where do you want to go?'),
  Scenario('interview', '💼', 'مقابلة شغل', 'جاوب على أسئلة بسيطة', 'Nice to meet you. Can you tell me about yourself?'),
];

/// Entry point: picks a scenario. Subscribers only.
class ChatHomeScreen extends StatelessWidget {
  const ChatHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar('اتكلم مع نور 🤖'),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          color: const Color(0xE60F2A70),
          child: const Row(children: [
            Text('🤖', style: TextStyle(fontSize: 40)),
            SizedBox(width: 12),
            Expanded(
              child: Text('نور مساعدة بالذكاء الاصطناعي. اتكلم معاها بالإنجليزي بصوتك أو اكتب، وهي هترد عليك وتصحّحلك غلطاتك بالعربي.',
                  style: TextStyle(fontSize: 15, height: 1.5)),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        const Text('اختار موقف تتمرّن عليه', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final s in scenarios)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(scenario: s))),
              child: Row(children: [
                Text(s.emoji, style: const TextStyle(fontSize: 30)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(s.sub, style: const TextStyle(color: kMute, fontSize: 13.5)),
                  ]),
                ),
                const Icon(Icons.chevron_left_rounded, color: kNeon, size: 28),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Opens the chat if subscribed and live, otherwise explains why not.
Future<void> openChat(BuildContext context) async {
  if (kChatUrl.isEmpty) {
    toast(context, 'المحادثة مع نور جاية في التحديث الجاي 🤖');
    return;
  }
  if (!Premium.active.value) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
    if (!Premium.active.value || !context.mounted) return;
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatHomeScreen()));
}

class _Msg {
  final bool me;
  final String text;
  String correction;
  _Msg(this.me, this.text, [this.correction = '']);
}

class ChatScreen extends StatefulWidget {
  final Scenario scenario;
  const ChatScreen({super.key, required this.scenario});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<_Msg> msgs = [];
  final ctl = TextEditingController();
  final scroll = ScrollController();
  bool busy = false, listening = false;
  int usedToday = 0;
  String device = '';

  @override
  void initState() {
    super.initState();
    msgs.add(_Msg(false, widget.scenario.opener));
    Voice.say(widget.scenario.opener);
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    final p = await SharedPreferences.getInstance();
    final n = DateTime.now();
    final today = '${n.year}-${n.month}-${n.day}';
    if (p.getString('chatDay') != today) {
      await p.setString('chatDay', today);
      await p.setInt('chatUsed', 0);
    }
    device = p.getString('deviceId') ?? '';
    if (device.isEmpty) {
      device = '${DateTime.now().microsecondsSinceEpoch}${identityHashCode(this)}';
      await p.setString('deviceId', device);
    }
    if (mounted) setState(() => usedToday = p.getInt('chatUsed') ?? 0);
  }

  Future<void> _countOne() async {
    final p = await SharedPreferences.getInstance();
    usedToday++;
    await p.setInt('chatUsed', usedToday);
  }

  @override
  void dispose() {
    Voice.stop();
    ctl.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _mic() async {
    if (busy || listening) return;
    setState(() => listening = true);
    final heard = await Ear.listenOnce(listenFor: const Duration(seconds: 20), pauseFor: const Duration(seconds: 3));
    if (!mounted) return;
    setState(() => listening = false);
    if (heard.isEmpty || heard.first.text.trim().isEmpty) {
      toast(context, Ear.lastError.isNotEmpty ? 'الميكروفون مش شغّال: اتأكد من الإذن والنت' : 'مسمعتش حاجة، جرّب تاني');
      return;
    }
    await _send(heard.first.text.trim());
  }

  Future<void> _send(String text) async {
    if (text.isEmpty || busy) return;
    if (usedToday >= kChatDailyLimit) {
      toast(context, 'خلّصت رسايل النهارده ($kChatDailyLimit). كمّل بكرة 🌙');
      return;
    }
    ctl.clear();
    final mine = _Msg(true, text);
    setState(() {
      msgs.add(mine);
      busy = true;
    });
    _toEnd();
    await _countOne();
    try {
      final history = [for (final m in msgs) {'role': m.me ? 'user' : 'assistant', 'content': m.text}];
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      final req = await client.postUrl(Uri.parse('$kChatUrl/chat'));
      req.headers
        ..contentType = ContentType.json
        ..set('x-app', 'com.khaled.taallam_lugha')
        ..set('x-device', device);
      req.add(utf8.encode(jsonEncode({'scenario': widget.scenario.id, 'level': Content.level, 'messages': history})));
      final res = await req.close().timeout(const Duration(seconds: 30));
      final body = await res.transform(utf8.decoder).join();
      client.close();
      if (res.statusCode == 429) throw 'slow';
      if (res.statusCode != 200) throw 'http ${res.statusCode}';
      final j = jsonDecode(body) as Map<String, dynamic>;
      final reply = (j['reply'] ?? '').toString();
      mine.correction = (j['correction'] ?? '').toString();
      if (!mounted) return;
      setState(() => msgs.add(_Msg(false, reply)));
      Voice.say(reply);
    } catch (e) {
      if (!mounted) return;
      toast(context, e == 'slow' ? 'استنى دقيقة وكمّل 🙏' : 'في مشكلة في الاتصال. اتأكد من النت وجرّب تاني');
    } finally {
      if (mounted) setState(() => busy = false);
      _toEnd();
    }
  }

  Widget _bubble(_Msg m) {
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: m.me ? kButtonGradient : null,
        color: m.me ? null : kCard,
        borderRadius: BorderRadius.circular(18),
        border: m.me ? null : Border.all(color: kLine),
        boxShadow: [BoxShadow(color: (m.me ? kPurple : kBlue).withValues(alpha: 0.3), blurRadius: 12)],
      ),
      child: enText(m.text, size: 16.5, weight: FontWeight.w600, align: TextAlign.left),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: m.me ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: m.me ? MainAxisAlignment.start : MainAxisAlignment.end,
            children: [
              if (!m.me)
                IconButton(
                  onPressed: () => Voice.say(m.text),
                  icon: const Icon(Icons.volume_up_rounded, color: kNeon),
                ),
              Flexible(child: bubble),
            ],
          ),
          if (m.me && m.correction.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 6),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0x33FFB38A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kWarn.withValues(alpha: 0.6)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('✏️ ', style: TextStyle(fontSize: 15)),
                Expanded(child: Text(m.correction, style: const TextStyle(fontSize: 14.5, height: 1.5, color: Color(0xFFFFE2CF)))),
              ]),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = (kChatDailyLimit - usedToday).clamp(0, kChatDailyLimit);
    return Scaffold(
      appBar: appBar('${widget.scenario.emoji} ${widget.scenario.title}'),
      body: Column(children: [
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            children: [
              for (final m in msgs) _bubble(m),
              if (busy)
                const Align(
                  alignment: Alignment.centerRight,
                  child: Padding(padding: EdgeInsets.all(8), child: Text('نور بتكتب…', style: TextStyle(color: kMute))),
                ),
            ],
          ),
        ),
        Text('باقي $left رسالة النهارده', style: const TextStyle(color: kMute, fontSize: 12)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(children: [
              GestureDetector(
                onTap: _mic,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: listening
                        ? const RadialGradient(colors: [Color(0xFFFFB3BF), Color(0xFFFF6B8A)])
                        : const RadialGradient(colors: [Color(0xFFC9E9FF), kBlue]),
                    boxShadow: [BoxShadow(color: (listening ? kBad : kBlue).withValues(alpha: 0.7), blurRadius: 16)],
                  ),
                  child: Icon(listening ? Icons.hearing_rounded : Icons.mic_rounded, color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: ctl,
                    enabled: !busy,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (t) => _send(t.trim()),
                    style: const TextStyle(color: kInk),
                    decoration: InputDecoration(
                      hintText: 'Type in English…',
                      hintStyle: const TextStyle(color: kMute),
                      filled: true,
                      fillColor: kCard,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: kLine)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: kLine)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: kNeon)),
                      suffixIcon: IconButton(
                        onPressed: busy ? null : () => _send(ctl.text.trim()),
                        icon: const Icon(Icons.send_rounded, color: kNeon),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
