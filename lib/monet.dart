import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import 'chat.dart' show kChatUrl;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui.dart';

// ---------------------------------------------------------------- IDs
// Google's official test IDs until the real AdMob units are created.
// Replace these (and tools/ci/admob_app_id.txt) with the real ones from AdMob.
class AdIds {
  // Real units in release builds; Google's test units while developing.
  static const banner = kReleaseMode
      ? 'ca-app-pub-2190356904946294/5261827585'
      : 'ca-app-pub-3940256099942544/6300978111';
  static const interstitial = kReleaseMode
      ? 'ca-app-pub-2190356904946294/4627402764'
      : 'ca-app-pub-3940256099942544/1033173712';
}

const String kSubId = 'pronunciation_monthly';
const String kSubYearId = 'pronunciation_yearly';
const Set<String> kSubIds = {kSubId, kSubYearId};
const String kManageSubUrl = 'https://play.google.com/store/account/subscriptions?package=$kPackageId';

// ---------------------------------------------------------------- subscription

class Premium {
  // Access code for Google Play reviewers (only its hash is stored here).
  static const int _reviewHash = 535091321;
  static DateTime? _reviewUntil;
  static bool get _review => _reviewUntil != null && DateTime.now().isBefore(_reviewUntil!);

  static int _fnv(String s) {
    var h = 0x811c9dc5;
    for (final b in s.codeUnits) {
      h ^= b;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  static Future<bool> redeem(String code) async {
    final c = code.trim().toUpperCase().replaceAll(' ', '');
    if (_fnv(c) != _reviewHash) return false;
    _reviewUntil = DateTime.now().add(const Duration(days: 30));
    final p = await SharedPreferences.getInstance();
    await p.setString('reviewUntil', _reviewUntil!.toIso8601String());
    await _set(true);
    return true;
  }

  static final ValueNotifier<bool> active = ValueNotifier(false);
  static ProductDetails? product; // monthly
  static ProductDetails? yearly;
  static String status = '';
  static StreamSubscription<List<PurchaseDetails>>? _sub;
  static final _iap = InAppPurchase.instance;

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    active.value = p.getBool('premium') ?? false;
    _reviewUntil = DateTime.tryParse(p.getString('reviewUntil') ?? '');
    if (_review) active.value = true;
    try {
      if (!await _iap.isAvailable()) return;
      _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      final r = await _iap.queryProductDetails(kSubIds);
      for (final d in r.productDetails) {
        if (d.id == kSubId) product ??= d;
        if (d.id == kSubYearId) yearly ??= d;
      }
      await refresh();
    } catch (_) {}
  }

  /// Asks Google Play which subscriptions are active right now.
  static Future<void> refresh() async {
    try {
      final add = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final resp = await add.queryPastPurchases();
      if (resp.error != null) return;
      var has = false;
      for (final pur in resp.pastPurchases) {
        if (kSubIds.contains(pur.productID)) {
          has = true;
          if (pur.pendingCompletePurchase) await _iap.completePurchase(pur);
        }
      }
      await _set(has || _review);
    } catch (_) {}
  }

  static Future<void> _set(bool v) async {
    active.value = v;
    final p = await SharedPreferences.getInstance();
    await p.setBool('premium', v);
    if (v) Ads.disposeAll();
  }

  static Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final pur in list) {
      if (!kSubIds.contains(pur.productID)) continue;
      if (pur.status == PurchaseStatus.purchased || pur.status == PurchaseStatus.restored) {
        await _set(true);
        status = 'تم الاشتراك ✅';
      } else if (pur.status == PurchaseStatus.error) {
        status = 'العملية ما كملتش، جرّب تاني';
      } else if (pur.status == PurchaseStatus.pending) {
        status = 'الدفع لسه قيد المراجعة';
      }
      if (pur.pendingCompletePurchase) await _iap.completePurchase(pur);
    }
  }

  static Future<bool> buy({bool year = false}) async {
    final pd = year ? yearly : product;
    if (pd == null) return false;
    try {
      return await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: pd));
    } catch (_) {
      return false;
    }
  }

  static Future<void> restore() async {
    try {
      await _iap.restorePurchases();
    } catch (_) {}
    await refresh();
  }
}

// ---------------------------------------------------------------- ads (free users only)

class Ads {
  static bool _ready = false;
  static InterstitialAd? _inter;
  static DateTime _last = DateTime.now();
  static const _every = Duration(minutes: 10);

  static Future<void> init() async {
    if (Premium.active.value) return;
    try {
      await _consent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(
        maxAdContentRating: MaxAdContentRating.t,
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.no,
      ));
      _ready = true;
      _loadInterstitial();
    } catch (_) {}
  }

  static Future<void> _consent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        ConsentForm.loadAndShowConsentFormIfRequired((_) {
          if (!done.isCompleted) done.complete();
        });
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future.timeout(const Duration(seconds: 12), onTimeout: () {});
  }

  static bool get enabled => _ready && !Premium.active.value;

  static void _loadInterstitial() {
    if (!enabled) return;
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _inter = ad,
        onAdFailedToLoad: (_) => _inter = null,
      ),
    );
  }

  /// Call at screen changes. Shows a full-screen ad at most once every 10 minutes.
  static void maybeShowInterstitial() {
    if (!enabled) return;
    final ad = _inter;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    if (DateTime.now().difference(_last) < _every) return;
    _inter = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _last = DateTime.now();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  static void disposeAll() {
    _inter?.dispose();
    _inter = null;
  }
}

/// Banner at the bottom of a screen. Shows nothing for subscribers.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});
  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (!Ads.enabled) return;
    final ad = BannerAd(
      adUnitId: AdIds.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (a, _) => a.dispose(),
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Premium.active,
      builder: (_, premium, __) {
        final ad = _ad;
        if (premium || !_loaded || ad == null) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- subscription screen

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});
  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  bool busy = false;
  bool year = true;

  Widget _plan({required bool selected, required String title, required String price, required String note, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xE60F2A70) : kCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? kNeon : kLine, width: selected ? 2 : 1),
          boxShadow: selected ? [BoxShadow(color: kPurple.withValues(alpha: 0.45), blurRadius: 16)] : null,
        ),
        child: Row(children: [
          Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? kNeon : kMute),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(note, style: const TextStyle(color: kMute, fontSize: 13)),
            ]),
          ),
          enText(price, size: 22, weight: FontWeight.w900),
        ]),
      ),
    );
  }

  Future<void> _askCode(BuildContext context) async {
    final ctl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('اكتب الكود'),
        content: Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(controller: ctl, autofocus: true, textCapitalization: TextCapitalization.characters),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('تفعيل')),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty) return;
    final ok = await Premium.redeem(code);
    if (!context.mounted) return;
    toast(context, ok ? 'تم تفعيل الفيديوهات ✅' : 'الكود غلط');
  }

  @override
  Widget build(BuildContext context) {
    final price = Premium.product?.price ?? r'$2.99';
    final yPrice = Premium.yearly?.price ?? r'$24.99';
    return Scaffold(
      appBar: appBar('اشتراك النطق'),
      body: ValueListenableBuilder<bool>(
        valueListenable: Premium.active,
        builder: (_, on, __) => ListView(padding: const EdgeInsets.all(18), children: [
          const SizedBox(height: 8),
          const Icon(Icons.workspace_premium_rounded, size: 76, color: Color(0xFFFFC94A)),
          const SizedBox(height: 8),
          Text(on ? 'إنت مشترك 🎉' : 'اشترك في «تعلم لغة» بلس',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          for (final f in [
            'فيديو لمعلّمة بتنطق كل كلمة بوضوح',
            'تقدر تبطّأ الفيديو وتشوف حركة البُق',
            kChatUrl.isEmpty ? 'محادثة بالإنجليزي مع نور بالذكاء الاصطناعي (قريبًا)' : 'محادثة بالإنجليزي مع نور بالذكاء الاصطناعي',
            'من غير أي إعلانات في التطبيق كله',
            'كل كلمات المستويات الجاية أول ما تنزل',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded, color: kGood),
                const SizedBox(width: 10),
                Expanded(child: Text(f, style: const TextStyle(fontSize: 16))),
              ]),
            ),
          const SizedBox(height: 16),
          if (!on) ...[
            _plan(
              selected: !year,
              title: 'شهري',
              price: price,
              note: 'في الشهر – تقدر تلغي في أي وقت',
              onTap: () => setState(() => year = false),
            ),
            const SizedBox(height: 10),
            _plan(
              selected: year,
              title: 'سنوي – وفّر 30٪',
              price: yPrice,
              note: 'في السنة – أرخص من الشهري',
              onTap: () => setState(() => year = true),
            ),
            const SizedBox(height: 16),
            GlowButton(
              label: busy ? 'لحظة…' : 'اشترك دلوقتي',
              icon: Icons.lock_open_rounded,
              onTap: busy
                  ? null
                  : () async {
                      if ((year ? Premium.yearly : Premium.product) == null) {
                        toast(context, 'الاشتراك مش متاح دلوقتي. اتأكد إنك مسجّل في جوجل بلاي ومتصل بالإنترنت.');
                        return;
                      }
                      setState(() => busy = true);
                      await Premium.buy(year: year);
                      if (mounted) setState(() => busy = false);
                    },
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () async {
                await Premium.restore();
                if (!context.mounted) return;
                toast(context, Premium.active.value ? 'رجّعنا اشتراكك ✅' : 'مفيش اشتراك فعّال على الحساب ده');
              },
              child: const Text('عندي اشتراك – استرجاع', style: TextStyle(color: kNeon)),
            ),
            TextButton(
              onPressed: () => _askCode(context),
              child: const Text('عندي كود', style: TextStyle(color: kMute)),
            ),
          ] else
            GlowButton(label: 'إدارة الاشتراك أو إلغاؤه', icon: Icons.settings_rounded, onTap: () => openUrl(kManageSubUrl)),
          const SizedBox(height: 14),
          const Text(
            'الاشتراك بيتجدد تلقائيًا كل شهر أو كل سنة (حسب اللي اخترته) من حسابك في جوجل بلاي، وتقدر تلغيه في أي وقت من إعدادات جوجل بلاي.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMute, fontSize: 13),
          ),
        ]),
      ),
    );
  }
}
