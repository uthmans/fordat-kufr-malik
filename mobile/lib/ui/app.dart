import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../domain/transit.dart';

class TransitApp extends StatefulWidget {
  final AppController controller;
  const TransitApp({super.key, required this.controller});
  @override
  State<TransitApp> createState() => _TransitAppState();
}

class _TransitAppState extends State<TransitApp> with WidgetsBindingObserver {
  int tab = 0;
  String? openedDriver;
  final navigatorKey = GlobalKey<NavigatorState>();
  AppController get c => widget.controller;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    openedDriver = c.owner?.id;
    if (openedDriver != null) {
      tab = 1;
    }
    c.addListener(_openRestoredDriver);
  }

  void _openRestoredDriver() {
    final id = c.owner?.id;
    if (id == openedDriver) {
      return;
    }
    openedDriver = id;
    if (id != null && mounted) {
      setState(() => tab = 1);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    c.removeListener(_openRestoredDriver);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) c.backgrounded();
    if (state == AppLifecycleState.resumed) {
      c.resumed();
      if (c.profileLocked) {
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) => MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Kufr Malik Transit',
      locale: Locale(c.ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: transitTheme(c.dark),
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(c.t('سرفيس كفر مالك', 'Kufr Malik Transit')),
            actions: [
              IconButton(
                tooltip: c.t('المظهر', 'Appearance'),
                onPressed: () {
                  c.dark = !c.dark;
                  unawaited(c.persist());
                  setState(() {});
                },
                icon: Icon(
                  c.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
              TextButton(
                onPressed: () {
                  // A message in the old language would otherwise stay on screen.
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  c.ar = !c.ar;
                  unawaited(c.persist());
                  setState(() {});
                },
                child: Text(c.ar ? 'EN' : 'العربية'),
              ),
            ],
          ),
          body: SafeArea(
            child: !c.ready
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      if (!c.online)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          color: Theme.of(context)
                              .colorScheme
                              .secondaryContainer,
                          child: Row(
                            children: [
                              const Icon(Icons.cloud_off_outlined, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.t(
                                    'دون إنترنت — عرض آخر التقارير',
                                    'Offline — showing last reports',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (c.error.isNotEmpty)
                        MaterialBanner(
                          content: Text(errorMessage(c, c.error)),
                          actions: [
                            if (c.error.startsWith('location_'))
                              TextButton(
                                onPressed: () => c.gps.openSettings(c.error),
                                child: Text(
                                  c.t('فتح الإعدادات', 'Open settings'),
                                ),
                              ),
                            TextButton(
                              onPressed: () {
                                c.error = '';
                                setState(() {});
                              },
                              child: Text(c.t('إغلاق', 'Dismiss')),
                            ),
                          ],
                        ),
                      Expanded(
                        child: IndexedStack(
                          index: tab,
                          children: [
                            PassengerHome(c: c),
                            DriverHome(c: c),
                            SettingsHome(c: c),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (value) => setState(() => tab = value),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.directions_bus_outlined),
                label: c.t('الرئيسية', 'Home'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.speed_outlined),
                label: c.t('السائق', 'Driver'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                label: c.t('المزيد', 'More'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Van amber: the one accent. Surfaces stay neutral so the route carries colour.
const amber = Color(0xffe69b00);

ThemeData transitTheme(bool dark) {
  final page = dark ? const Color(0xff141415) : const Color(0xfffafafa);
  final card = dark ? const Color(0xff19191b) : Colors.white;
  final raised = dark ? const Color(0xff232325) : const Color(0xfff4f4f5);
  final ink = dark ? const Color(0xffededed) : const Color(0xff171717);
  final soft = dark ? const Color(0xffa1a1a6) : const Color(0xff525252);
  final muted = dark ? const Color(0xff85858b) : const Color(0xff737373);
  final hairline = ink.withValues(alpha: 0.08);
  final tint = dark ? const Color(0xff3a2c0c) : const Color(0xfffbeccb);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: amber,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: amber,
        onPrimary: const Color(0xff171717),
        secondaryContainer: tint,
        onSecondaryContainer: ink,
        surface: card,
        onSurface: ink,
        onSurfaceVariant: soft,
        outline: muted,
        outlineVariant: hairline,
        surfaceContainerLowest: page,
        surfaceContainerLow: card,
        surfaceContainer: card,
        surfaceContainerHigh: raised,
        surfaceContainerHighest: raised,
        surfaceTint: Colors.transparent,
      );
  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  );
  final quiet = ButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled) ? muted : ink,
    ),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'IBMPlexSansArabic',
    scaffoldBackgroundColor: page,
    dividerColor: hairline,
    textTheme: TextTheme(
      titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      titleMedium: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: const TextStyle(fontSize: 16, height: 1.6),
      bodyMedium: TextStyle(fontSize: 15, height: 1.6, color: ink),
      // Small text carries key facts (last seen, why nothing is live): about 7:1 contrast, not the bare 4.5:1.
      bodySmall: TextStyle(fontSize: 13, height: 1.5, color: soft),
      labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: page,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'IBMPlexSansArabic',
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      shape: Border(bottom: BorderSide(color: hairline)),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: hairline),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      indicatorColor: tint,
      elevation: 0,
      height: 68,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: raised,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: amber, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: control,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: control,
        side: BorderSide(color: ink.withValues(alpha: 0.16)),
      ).merge(quiet),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: control,
      ).merge(quiet),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: card,
      selectedColor: tint,
      side: BorderSide(color: ink.withValues(alpha: 0.12)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      showCheckmark: false,
    ),
    listTileTheme: ListTileThemeData(iconColor: soft),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      textColor: ink,
      collapsedTextColor: soft,
      iconColor: soft,
      collapsedIconColor: soft,
    ),
  );
}

/// One digit system and one clock format everywhere: 08:05, or 30/11 08:05 on an older day.
String stamp(int ms, int now) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
  final today = DateTime.fromMillisecondsSinceEpoch(now).toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  final clock = '${two(t.hour)}:${two(t.minute)}';
  return t.year == today.year && t.month == today.month && t.day == today.day
      ? clock
      : '${t.day}/${t.month} $clock';
}

String errorMessage(AppController c, String code) => switch (code) {
  'invalid_code' => c.t(
    'تحقق من رمز الدخول (6–8 أرقام).',
    'Check your PIN (6–8 digits).',
  ),
  'rate_limited' => c.t(
    'محاولات كثيرة. انتظر مدة تصل إلى ساعة.',
    'Too many attempts. Wait up to an hour.',
  ),
  'invalid_session' => c.t(
    'انتهت صلاحية الدخول. أدخل رمزك مجدداً.',
    'Your sign-in expired. Enter your PIN again.',
  ),
  'location_denied' => c.t(
    'اسمح بالموقع من إعدادات الهاتف، ثم حاول مجدداً.',
    'Allow location in phone settings, then retry.',
  ),
  'location_disabled' => c.t('شغّل موقع الهاتف.', 'Turn on phone location.'),
  'location_approximate' => c.t(
    'الموقع التقريبي لا يكفي. فعّل الموقع الدقيق لهذا التطبيق من إعدادات الهاتف.',
    'Approximate location is not enough. Turn on precise location for this app in phone settings.',
  ),
  'secure_storage' => c.t(
    'تعذر حفظ الدخول بأمان على هذا الهاتف.',
    'Could not securely save sign-in on this phone.',
  ),
  'storage' => c.t('تعذر حفظ البيانات المحلية.', 'Could not save local data.'),
  _ => c.t(
    'تعذر الاتصال. تحقق من الإنترنت وحاول مجدداً.',
    'Could not connect. Check internet and retry.',
  ),
};

class Panel extends StatelessWidget {
  final Widget child;
  const Panel({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

// Closer to its own items than to the section above.
Widget heading(String text) => Padding(
  padding: const EdgeInsets.only(top: 24, bottom: 8),
  child: Text(
    text,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
  ),
);

/// Opens [uri] in another app. When a [number] is given and nothing can open
/// the link (no phone line, WhatsApp not installed), shows that number to copy.
Future<void> openLink(
  BuildContext context,
  Uri uri, {
  String? number,
  String? arabicReason,
  String? englishReason,
}) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) {
    _cannotOpen(context, number, arabicReason, englishReason);
  }
}

void _cannotOpen(
  BuildContext context,
  String? number,
  String? arabicReason,
  String? englishReason,
) {
  final arabic = Localizations.localeOf(context).languageCode == 'ar';
  final reason = arabic
      ? (arabicReason ?? 'تعذر فتح هذا التطبيق.')
      : (englishReason ?? 'Could not open this app.');
  final shown = number == null ? null : '+$number';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 10),
      // A snackbar with a button stays forever by default; this one is only a hint.
      persist: false,
      content: Text(
        shown == null
            ? reason
            : arabic
            // Isolate the number so "+970…" reads left to right inside Arabic.
            ? '$reason رقم السائق: ${String.fromCharCode(0x2066)}$shown${String.fromCharCode(0x2069)}'
            : '$reason Driver’s number: $shown',
      ),
      action: shown == null
          ? null
          : SnackBarAction(
              label: arabic ? 'نسخ الرقم' : 'Copy number',
              onPressed: () => Clipboard.setData(ClipboardData(text: shown)),
            ),
    ),
  );
}

// The app link, not wa.me: wa.me falls back to a browser page when WhatsApp is missing.
Uri whatsApp(String number, [String? text]) => Uri(
  scheme: 'whatsapp',
  host: 'send',
  queryParameters: {'phone': number, 'text': ?text},
);

Future<void> openWhatsApp(
  BuildContext context,
  String number, [
  String? text,
]) => openLink(
  context,
  whatsApp(number, text),
  number: number,
  arabicReason: 'واتساب غير مثبت على هذا الهاتف.',
  englishReason: 'WhatsApp is not installed on this phone.',
);

class ContactButtons extends StatelessWidget {
  final AppController c;
  final Driver driver;
  const ContactButtons({super.key, required this.c, required this.driver});
  @override
  Widget build(BuildContext context) {
    final number = phoneDigits(driver.phone);
    if (c.demo) {
      return Text(
        c.t(
          'معاينة فقط — الاتصال والحجز معطّلان',
          'Preview only — contact and booking disabled',
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: number == null
              ? null
              : () => openLink(
                  context,
                  Uri(scheme: 'tel', path: '+$number'),
                  number: number,
                  arabicReason: 'لا يمكن الاتصال من هذا الجهاز.',
                  englishReason: 'This device can’t place calls.',
                ),
          icon: const Icon(Icons.phone_outlined),
          label: Text(c.t('اتصال', 'Call')),
        ),
        OutlinedButton.icon(
          onPressed: number == null
              ? null
              : () => openWhatsApp(context, number),
          icon: const Icon(Icons.chat_outlined),
          label: Text(c.t('واتساب', 'WhatsApp')),
        ),
        TextButton.icon(
          onPressed: number == null
              ? null
              : () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => Reservation(c: c, driver: driver),
                ),
          icon: const Icon(Icons.event_seat_outlined),
          label: Text(c.t('طلب مقعد', 'Request seats')),
        ),
      ],
    );
  }
}

class PassengerHome extends StatelessWidget {
  final AppController c;
  const PassengerHome({super.key, required this.c});
  @override
  Widget build(BuildContext context) {
    final now = epoch(),
        live = c.visibleReports.where((r) => r.live(epoch())).toList(),
        old = c.visibleReports.where((r) => r.lastSeen(epoch())).toList()
          ..sort((a, b) => b.driver.fixTime.compareTo(a.driver.fixTime));
    return RefreshIndicator(
      onRefresh: c.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (c.demo)
            Panel(
              child: Text(
                c.t(
                  'معاينة المسؤول فقط — بيانات تجريبية غير منشورة',
                  'Owner preview only — unpublished demo data',
                ),
              ),
            ),
          RouteDrawing(c: c, reports: [...live, ...old]),
          heading(c.t('السائقون المتاحون', 'Available drivers')),
          if (live.isEmpty)
            Panel(
              child: Text(
                c.t(
                  'لا توجد تحديثات حديثة. اتصل بالسائق للتأكد.',
                  'No recent updates. Call a driver to check.',
                ),
              ),
            ),
          for (final r in live) DriverCard(c: c, report: r),
          if (old.isNotEmpty)
            heading(
              c.t(
                'آخر ظهور — التوفر غير مؤكد',
                'Last seen — availability unconfirmed',
              ),
            ),
          for (final r in old) DriverCard(c: c, report: r),
          heading(c.t('جميع السائقين', 'All drivers')),
          for (final d in c.roster)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name(c.ar),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  ContactButtons(c: c, driver: d),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            c.t(
              'الحجز طلب يحتاج تأكيد السائق. المواقع القديمة ليست تتبعاً مباشراً.',
              'Seat requests need driver confirmation. Old locations are not live tracking.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            c.t(
              'آخر فحص ${stamp(now, now)} · اسحب للتحديث',
              'Checked ${stamp(now, now)} · Pull down to refresh',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

// Amber as text needs a darker shade on light surfaces to stay readable.
Color amberInk(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? amber
    : const Color(0xff8a5a00);

double progressOf(Driver d) => project(
  (d.location['lat'] as num).toDouble(),
  (d.location['lng'] as num).toDouble(),
).progress;

class DriverCard extends StatelessWidget {
  final AppController c;
  final Report report;
  const DriverCard({super.key, required this.c, required this.report});
  @override
  Widget build(BuildContext context) {
    final d = report.driver, now = epoch(), live = report.live(epoch());
    final seats = live && d.seatsKnown(now), vacant = d.capacity - d.passengers;
    final departure = live ? departureLabel(d, now, c.ar) : null;
    final text = Theme.of(context).textTheme;
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(d.name(c.ar), style: text.titleMedium)),
              if (departure != null)
                Text(
                  departure,
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: amberInk(context),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            live
                ? '${d.data[c.ar ? 'currentStopAr' : 'currentStopEn']} · ${destinationLabel(d, c.ar)}'
                : lastSeenLabel(d.fixTime, now, c.ar),
            style: text.bodyMedium?.copyWith(color: soft),
          ),
          if (d.fixTime > 0) ...[
            const SizedBox(height: 12),
            RouteStrip(ar: c.ar, live: live, progress: progressOf(d)),
          ],
          const SizedBox(height: 12),
          Text(
            seats
                ? (vacant == 0
                      ? c.t('مكتمل', 'Full')
                      : c.t('متبقي $vacant مقاعد', '$vacant seats available'))
                : c.t('اتصل للتأكد من التوفر', 'Call to check availability'),
            style: seats
                ? text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)
                : text.bodyMedium,
          ),
          if (!live)
            Text(
              c.t('الموقع لا يتحدّث', 'Location not updating'),
              style: text.bodySmall,
            ),
          const SizedBox(height: 12),
          ContactButtons(c: c, driver: d),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(c.t('تفاصيل الرحلة', 'Trip details')),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${live ? '' : c.t('آخر بلاغ: ', 'Last report: ')}${d.data[c.ar ? 'proximityStatusAr' : 'proximityStatusEn']}',
                ),
                subtitle: d.fixTime > 0
                    ? Text(
                        c.t(
                          'آخر موقع ${stamp(d.fixTime, now)}',
                          'Last location ${stamp(d.fixTime, now)}',
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The route in miniature: where this van is between Kufr Malik and Al-Mawqif.
/// Kufr Malik sits at the reading start, which is also its side on a north-up map.
class RouteStrip extends StatelessWidget {
  final bool ar, live;
  final double progress;
  const RouteStrip({
    super.key,
    required this.ar,
    required this.live,
    required this.progress,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final road = scheme.onSurface.withValues(alpha: 0.14);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, box) {
          double x(double p) => (box.maxWidth - 12) * (ar ? 100 - p : p) / 100;
          return SizedBox(
            height: 12,
            child: Stack(
              children: [
                Positioned(
                  left: 6,
                  right: 6,
                  top: 5,
                  child: Container(height: 2, color: road),
                ),
                for (final place in route)
                  Positioned(
                    left: x(place.progress) + 3,
                    top: 3,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.surface,
                        border: Border.all(color: road, width: 1.5),
                      ),
                    ),
                  ),
                Positioned(
                  left: x(progress),
                  top: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: live ? amber : scheme.outline,
                      border: Border.all(color: scheme.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

Widget legendDot(BuildContext context, Color color, String label) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
    const SizedBox(width: 6),
    Text(label, style: Theme.of(context).textTheme.bodySmall),
  ],
);

class RouteDrawing extends StatelessWidget {
  final AppController c;
  final List<Report> reports;
  const RouteDrawing({super.key, required this.c, required this.reports});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final now = epoch();
    // Off-route vans stay on the line, at its nearest point; they are named below.
    final corridor = reports;
    final alternate = reports
        .where((r) => r.driver.data['isDetour'] == true)
        .toList();
    // Van labels grow with the phone's text size instead of clipping.
    final pill = math.max(
      28.0,
      MediaQuery.textScalerOf(context).scale(13) * 1.6 + 8,
    );
    final row = pill + 8;
    final road = scheme.onSurface.withValues(alpha: 0.14);
    final anyLive = corridor.any((r) => r.live(now));
    // Centre line of the road, below one row per van.
    final base = 12.0 + corridor.length * row;
    double fraction(double p) => (c.ar ? 100 - p : p) / 100;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wraps the legend under the title at large text sizes.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                c.t('مسار السائقين', 'Driver route'),
                style: text.titleMedium,
              ),
              Wrap(
                spacing: 12,
                children: [
                  legendDot(context, amber, c.t('مباشر', 'Live')),
                  legendDot(
                    context,
                    scheme.outline,
                    c.t('آخر ظهور', 'Last seen'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, box) {
                double x(double p) => 8 + (box.maxWidth - 16) * fraction(p);
                // A van a few pixels from a stop sits on it, so the stop dot isn't half-covered.
                double vanX(double p) {
                  for (final place in route) {
                    if ((x(p) - x(place.progress)).abs() < 8) {
                      return x(place.progress);
                    }
                  }
                  return x(p);
                }

                List<Widget> van(int i) {
                  final r = corridor[i];
                  final p = progressOf(r.driver);
                  final at = vanX(p);
                  final live = r.live(now);
                  final tone = live ? amber : scheme.outline;
                  return [
                    Positioned(
                      left: at - 0.5,
                      top: i * row + pill,
                      width: 1,
                      height: base - i * row - pill,
                      child: ColoredBox(color: tone),
                    ),
                    Positioned(
                      left: at - 7,
                      top: base - 7,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tone,
                          border: Border.all(color: scheme.surface, width: 2),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: i * row,
                      child: Align(
                        alignment: Alignment(
                          -1 + 2 * (at - 8) / (box.maxWidth - 16),
                          0,
                        ),
                        child: Container(
                          height: pill,
                          constraints: BoxConstraints(
                            maxWidth: box.maxWidth * 0.7,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: live
                                ? amber
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            textDirection: c.ar
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            children: [
                              Icon(
                                Icons.airport_shuttle_outlined,
                                size: 16,
                                color: live
                                    ? scheme.onPrimary
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  r.driver.name(c.ar),
                                  textDirection: c.ar
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: live
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ];
                }

                return SizedBox(
                  height: base + 12,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 8,
                        right: 8,
                        top: base - 2,
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: road,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      for (final place in route)
                        Positioned(
                          left: x(place.progress) - 6,
                          top: base - 6,
                          child: Tooltip(
                            message: c.ar ? place.ar : place.en,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    place.progress == 0 || place.progress == 100
                                    ? scheme.onSurface
                                    : scheme.surface,
                                border: Border.all(
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.4,
                                  ),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      for (var i = 0; i < corridor.length; i++) ...van(i),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, end) in [
                (c.t('كفر مالك', 'Kufr Malik'), TextAlign.start),
                (c.t('الموقف', 'Ramallah'), TextAlign.end),
              ])
                Flexible(
                  child: Text(
                    label,
                    textAlign: end,
                    style: text.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          if (!anyLive)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                corridor.isEmpty
                    ? c.t(
                        'لا توجد سيارات على الخط الآن.',
                        'No vans are on the route right now.',
                      )
                    : c.t(
                        'لا توجد سيارات مباشرة الآن. العلامات الرمادية تُظهر آخر مكان معروف.',
                        'No vans are live right now. Grey markers show where vans were last seen.',
                      ),
                style: text.bodySmall,
              ),
            ),
          if (alternate.isNotEmpty) ...[
            const Divider(height: 32),
            Text(
              c.t(
                'على طريق بديل — يظهرون عند أقرب نقطة على الخط',
                'On another road — shown at the nearest point on the line',
              ),
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
            for (final r in alternate)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '${r.driver.name(c.ar)} · ${r.driver.data[c.ar ? 'detourNameAr' : 'detourNameEn'] ?? c.t('خارج المسار المرسوم', 'Outside mapped route')}\n',
                      ),
                      TextSpan(
                        text: r.live(now)
                            ? c.t('موقع حديث', 'Recent location')
                            : lastSeenLabel(r.driver.fixTime, now, c.ar),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class Reservation extends StatefulWidget {
  final AppController c;
  final Driver driver;
  const Reservation({super.key, required this.c, required this.driver});
  @override
  State<Reservation> createState() => _ReservationState();
}

class _ReservationState extends State<Reservation> {
  late final TextEditingController name = TextEditingController(
    text: widget.c.villagerName,
  );
  int seats = 1;
  bool busy = false, prepared = false;
  String error = '';
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        // Keyboard, or else the iPhone home bar, plus breathing room.
        math.max(
              MediaQuery.viewInsetsOf(context).bottom,
              MediaQuery.paddingOf(context).bottom,
            ) +
            24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading(c.t('طلب مقاعد', 'Request seats')),
            Text(
              c.t(
                'أرسل الطلب عبر واتساب وانتظر تأكيد السائق.',
                'Send through WhatsApp and wait for the driver’s confirmation.',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              readOnly: prepared,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: c.t('اسمك / تعديل الاسم', 'Your name / Edit name'),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 36,
                  onPressed: seats > 1 && !prepared
                      ? () => setState(() => seats--)
                      : null,
                  tooltip: c.t('تقليل المقاعد', 'Fewer seats'),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    '$seats',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                IconButton(
                  iconSize: 36,
                  onPressed: seats < widget.driver.capacity && !prepared
                      ? () => setState(() => seats++)
                      : null,
                  tooltip: c.t('زيادة المقاعد', 'More seats'),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (error.isNotEmpty) Text(error),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      if (name.text.trim().isEmpty) {
                        setState(
                          () => error = c.t('أدخل اسمك', 'Enter your name'),
                        );
                        return;
                      }
                      setState(() => busy = true);
                      try {
                        if (!prepared) {
                          await c.saveRequest(widget.driver, name.text, seats);
                          prepared = true;
                        }
                        final number = phoneDigits(widget.driver.phone);
                        if (number == null) return;
                        final text = c.t(
                          'مرحبا ${widget.driver.name(true)}، أنا ${name.text.trim()} وأطلب $seats مقاعد. الرجاء تأكيد التوفر.',
                          'Hello ${widget.driver.name(false)}, I am ${name.text.trim()} and request $seats seats. Please confirm availability.',
                        );
                        if (context.mounted) {
                          await openWhatsApp(context, number, text);
                        }
                      } catch (_) {
                        if (mounted) {
                          setState(
                            () => error = c.t(
                              'تعذر تجهيز الطلب',
                              'Could not prepare request',
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              icon: const Icon(Icons.chat_outlined),
              label: Text(c.t('فتح واتساب', 'Open WhatsApp')),
            ),
          ],
        ),
      ),
    );
  }
}

class DriverHome extends StatefulWidget {
  final AppController c;
  const DriverHome({super.key, required this.c});
  @override
  State<DriverHome> createState() => _DriverHomeState();
}

class _DriverHomeState extends State<DriverHome> {
  String selected = 'driver-1';
  final pin = TextEditingController();
  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c, d = c.owner;
    if (d != null && c.profileLocked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: c.unlockProfile,
                child: Text(
                  c.t('فتح ملفي بقفل الهاتف', 'Unlock my driver profile'),
                ),
              ),
              TextButton(
                onPressed: c.logout,
                child: Text(c.t('تغيير السائق', 'Switch driver')),
              ),
            ],
          ),
        ),
      );
    }
    if (d == null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          heading(c.t('دخول السائق', 'Driver sign-in')),
          if (c.hasSavedSession)
            FilledButton.icon(
              onPressed: c.busy ? null : c.restore,
              icon: const Icon(Icons.lock_open),
              label: Text(c.t('فتح ملفي المحفوظ', 'Unlock my saved profile')),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final driver in c.roster)
                ChoiceChip(
                  label: Text(driver.name(c.ar)),
                  selected: selected == driver.id,
                  onSelected: c.busy
                      ? null
                      : (_) => setState(() => selected = driver.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: pin,
            obscureText: true,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.number,
            maxLength: 8,
            decoration: InputDecoration(
              labelText: c.t(
                'الرمز الخاص (6–8 أرقام)',
                'Private PIN (6–8 digits)',
              ),
            ),
          ),
          FilledButton(
            onPressed: c.busy
                ? null
                : () async {
                    await c.login(selected, pin.text);
                    pin.clear();
                  },
            child: Text(c.t('دخول', 'Sign in')),
          ),
          const SizedBox(height: 12),
          Text(
            c.t(
              'نسيت الرمز؟ راجع المسؤول. دخولك محفوظ على هذا الهاتف.',
              'Forgot your PIN? Ask the administrator. Your sign-in is remembered on this phone.',
            ),
          ),
        ],
      );
    }
    final tracking = c.publisher.active && d.duty;
    final localRequests = c.requests
        .where((r) => r['driverId'] == d.id)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        heading(d.name(c.ar)),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: c.sharingState == 'starting'
                    ? () => c.stopSharing()
                    : tracking
                    ? () => c.stopSharing()
                    : () => c.startSharing(),
                icon: Icon(
                  tracking ? Icons.stop_circle_outlined : Icons.my_location,
                ),
                label: Text(
                  c.sharingState == 'starting'
                      ? c.t('إلغاء', 'Cancel')
                      : tracking
                      ? c.t('إيقاف مشاركة الموقع', 'Stop location sharing')
                      : c.t(
                          'بدء الدوام ومشاركة موقعي',
                          'Start shift and share location',
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: switch (c.sharingState) {
                        'live' => const Color(0xff16a34a),
                        'location_error' ||
                        'conflict' => Theme.of(context).colorScheme.error,
                        'recovering' ||
                        'waiting_gps' ||
                        'gps_stale' ||
                        'starting' ||
                        'waiting' ||
                        'pending' => amber,
                        _ => Theme.of(context).colorScheme.outline,
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(sharingLabel(c))),
                ],
              ),
              if (c.gpsDebug != null && c.sharingState != 'live')
                Text(
                  c.gpsDebug!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (c.sharingState == 'location_error')
                TextButton(
                  onPressed: () => c.gps.openSettings('location_error'),
                  child: Text(c.t('فتح إعدادات الهاتف', 'Open phone settings')),
                ),
              if (c.conflict != null) ...[
                Text(
                  c.t(
                    'تختلف البيانات بين الهاتف وآخر تحديث. اختر ما تريد استخدامه:',
                    'Phone settings differ from the published report. Choose which to use:',
                  ),
                ),
                Text(
                  '${c.t('الهاتف', 'Phone')}: ${d.passengers}/${d.capacity} · ${c.t('المنشور', 'Published')}: ${c.conflict!.driver.passengers}/${c.conflict!.driver.capacity}',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => c.startSharing(
                        usePhone: true,
                        confirmedRevision: c.conflict!.revision,
                        confirmedSignature: canonical(operationalSettings(d)),
                      ),
                      child: Text(c.t('بيانات الهاتف', 'Phone settings')),
                    ),
                    OutlinedButton(
                      onPressed: () => c.startSharing(
                        usePhone: false,
                        confirmedRevision: c.conflict!.revision,
                        confirmedSignature: canonical(operationalSettings(d)),
                      ),
                      child: Text(
                        c.t('البيانات المنشورة', 'Published settings'),
                      ),
                    ),
                  ],
                ),
              ],
              if (d.duty)
                TextButton(
                  onPressed: c.endShift,
                  child: Text(c.t('إنهاء الدوام', 'End shift')),
                ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => DriverSecurity(c: c),
          ),
          icon: const Icon(Icons.lock_outline),
          label: Text(
            c.t('ملفي والرمز وقفل الهاتف', 'My profile, PIN and phone unlock'),
          ),
        ),
        heading(c.t('عدد الركاب', 'Passenger count')),
        Panel(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    onPressed: d.passengers > 0
                        ? () => c.update({
                            'passengers': d.passengers - 1,
                            'seatCountUpdatedAt': epoch(),
                            'lastActiveTime': epoch(),
                          })
                        : null,
                    tooltip: c.t('تقليل عدد الركاب', 'Decrease passengers'),
                    icon: const Icon(Icons.remove_circle_outline, size: 36),
                  ),
                  Text(
                    '${d.passengers} / ${d.capacity}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w500,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  IconButton(
                    onPressed: d.passengers < d.capacity
                        ? () => c.update({
                            'passengers': d.passengers + 1,
                            'seatCountUpdatedAt': epoch(),
                            'lastActiveTime': epoch(),
                          })
                        : null,
                    tooltip: c.t('زيادة عدد الركاب', 'Increase passengers'),
                    icon: const Icon(Icons.add_circle_outline, size: 36),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => c.update({
                  'seatCountUpdatedAt': epoch(),
                  'lastActiveTime': epoch(),
                }),
                child: Text(c.t('تأكيد العدد الحالي', 'Confirm current count')),
              ),
            ],
          ),
        ),
        heading(c.t('متى ستغادر؟', 'When are you leaving?')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in [
              ('in_10_mins', 'بعد 10 دقائق', 'In 10 min'),
              ('in_5_mins', 'بعد 5 دقائق', 'In 5 min'),
              ('leaving_now', 'طالع الآن', 'Leaving now'),
            ])
              OutlinedButton(
                onPressed: () => c.update({
                  'departureCountdown': item.$1,
                  'departureCountdownSetAt': epoch(),
                  'lastActiveTime': epoch(),
                }),
                child: Text(c.t(item.$2, item.$3)),
              ),
          ],
        ),
        heading(c.t('المناوبة', 'Shift')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in [
              ('regular_day', 'نهاري', 'Day'),
              ('after_maghrib', 'بعد المغرب', 'After Maghrib'),
              ('after_isha', 'بعد العشاء', 'After Isha'),
              ('final_trip', 'آخر رحلة', 'Final trip'),
            ])
              ChoiceChip(
                label: Text(c.t(item.$2, item.$3)),
                selected: d.data['prayerShift'] == item.$1,
                onSelected: (_) => c.update({
                  'prayerShift': item.$1,
                  'isLateShift':
                      item.$1 == 'after_maghrib' || item.$1 == 'after_isha',
                }),
              ),
          ],
        ),
        heading(c.t('الطلبات المحلية', 'Requests on this phone')),
        Text(
          c.t(
            'طلبات واتساب لا تنتقل تلقائياً إلى هذه القائمة. تأكيد السائق في واتساب مطلوب.',
            'WhatsApp requests do not automatically appear here. Confirm with the passenger in WhatsApp.',
          ),
        ),
        for (final request in localRequests)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${request['passengerName']} · ${c.t('${request['seatCount']} مقاعد', '${request['seatCount']} seats')}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(switch (request['status']) {
                  'pending' => c.t('بانتظار ردك', 'Waiting for you'),
                  'accepted' || 'confirmed' => c.t('تم التأكيد', 'Confirmed'),
                  'declined' => c.t('مرفوض', 'Declined'),
                  _ => '${request['status']}',
                }, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                if (request['status'] == 'pending')
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          if (!c.decideRequest(request['id'] as String, true)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  c.t(
                                    'لا توجد مقاعد كافية أو الدوام متوقف.',
                                    'Not enough seats, or you are off duty.',
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(c.t('تأكيد الركاب', 'Confirm passengers')),
                      ),
                      TextButton(
                        onPressed: () =>
                            c.decideRequest(request['id'] as String, false),
                        child: Text(c.t('رفض', 'Decline')),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        heading(c.t('سجل الرحلات', 'Trip history')),
        OutlinedButton(
          onPressed: () =>
              showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(c.t('أرشفة الرحلة؟', 'Archive this trip?')),
                  content: Text(
                    c.t(
                      'سيُحفظ العدد ويبدأ عدد الركاب من صفر.',
                      'Save this trip and reset the passenger count to zero.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(c.t('إلغاء', 'Cancel')),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(c.t('أرشفة', 'Archive')),
                    ),
                  ],
                ),
              ).then((yes) {
                if (yes == true) c.archiveTrip();
              }),
          child: Text(
            c.t(
              'أرشفة الرحلة وبدء رحلة جديدة',
              'Archive trip and start a new one',
            ),
          ),
        ),
        for (final trip
            in c.archives.where((a) => a['driverId'] == d.id).toList().reversed)
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(
              '${trip['passengersCount']} ${c.t('ركاب', 'passengers')}',
            ),
            subtitle: Text(stamp(trip['timestamp'] as int, epoch())),
          ),
        TextButton.icon(
          onPressed: c.logout,
          icon: const Icon(Icons.logout),
          label: Text(
            c.t('تغيير السائق / تسجيل الخروج', 'Switch driver / Sign out'),
          ),
        ),
      ],
    );
  }
}

String sharingLabel(AppController c) => switch (c.sharingState) {
  'live' => c.t('تم نشر موقعك وتحديثاتك', 'Location and updates published'),
  'recovering' => c.t(
    'جارٍ استئناف المشاركة تلقائياً…',
    'Reconnecting automatically…',
  ),
  'waiting_gps' || 'gps_stale' => c.t(
    'بانتظار موقع حديث من الهاتف',
    'Waiting for a fresh phone location',
  ),
  'starting' || 'waiting' => c.t('جارٍ بدء المشاركة…', 'Starting sharing…'),
  'off_duty' => c.t('تم نشر أنك خارج الدوام', 'Off-duty status published'),
  'pending' => c.t('جارٍ إرسال التغييرات…', 'Sending changes…'),
  'conflict' => c.t(
    'يلزم اختيار البيانات الصحيحة',
    'Choose the correct settings',
  ),
  'location_error' => c.t(
    'تعذر تحديد الموقع. تحقق من إعدادات الهاتف.',
    'Location unavailable. Check phone settings.',
  ),
  _ => c.t('المشاركة متوقفة', 'Not sharing'),
};

class DriverSecurity extends StatefulWidget {
  final AppController c;
  const DriverSecurity({super.key, required this.c});
  @override
  State<DriverSecurity> createState() => _DriverSecurityState();
}

class _DriverSecurityState extends State<DriverSecurity> {
  final current = TextEditingController(),
      next = TextEditingController(),
      repeat = TextEditingController();
  String message = '';
  bool busy = false;
  @override
  void dispose() {
    current.dispose();
    next.dispose();
    repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        // Keyboard, or else the iPhone home bar, plus breathing room.
        math.max(
              MediaQuery.viewInsetsOf(context).bottom,
              MediaQuery.paddingOf(context).bottom,
            ) +
            24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            heading(c.t('الرمز وقفل الهاتف', 'PIN and phone unlock')),
            Text(
              c.t(
                'دخولك محفوظ بأمان على هذا الهاتف.',
                'Your sign-in is securely remembered on this phone.',
              ),
            ),
            const SizedBox(height: 16),
            for (final item in [
              (current, c.t('الرمز الحالي', 'Current PIN')),
              (next, c.t('رمز جديد (6–8 أرقام)', 'New PIN (6–8 digits)')),
              (repeat, c.t('أعد كتابة الرمز', 'Repeat PIN')),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: item.$1,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(labelText: item.$2),
                ),
              ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (normalizePin(next.text) !=
                              normalizePin(repeat.text) ||
                          !RegExp(r'^\d{6,8}$')
                              .hasMatch(normalizePin(next.text))) {
                        setState(
                          () => message = c.t(
                            'أدخل رمزاً من 6–8 أرقام بنفس الشكل مرتين.',
                            'Enter the same 6–8 digit PIN twice.',
                          ),
                        );
                        return;
                      }
                      setState(() => busy = true);
                      await c.changePin(current.text, next.text);
                      if (!mounted) return;
                      setState(() {
                        busy = false;
                        message = c.error.isEmpty
                            ? c.t(
                                'تم تغيير الرمز. أعد بدء مشاركة الموقع عند العمل.',
                                'PIN changed. Start sharing again when working.',
                              )
                            : errorMessage(c, c.error);
                      });
                      if (c.error.isEmpty) {
                        current.clear();
                        next.clear();
                        repeat.clear();
                      }
                    },
              child: Text(c.t('تغيير الرمز', 'Change PIN')),
            ),
            if (message.isNotEmpty)
              Padding(padding: const EdgeInsets.all(8), child: Text(message)),
            const Divider(height: 32),
            OutlinedButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => EditDriver(c: c),
              ),
              icon: const Icon(Icons.edit_outlined),
              label: Text(c.t('تعديل بياناتي', 'Edit my profile')),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                c.t(
                  'فتح الملف ببصمة أو قفل الهاتف',
                  'Unlock profile with fingerprint or phone lock',
                ),
              ),
              subtitle: Text(
                c.t(
                  'يحمي الدخول المحفوظ. لا يغير رمز السائق ولا يستبدل التحقق من الخادم.',
                  'Protects saved sign-in. Does not change your driver PIN or replace server verification.',
                ),
              ),
              value: c.lockEnabled,
              onChanged: busy
                  ? null
                  : (value) async {
                      setState(() => busy = true);
                      final ok = await c.enableUnlock(value);
                      if (mounted) {
                        setState(() {
                          busy = false;
                          if (!ok) {
                            message = c.t(
                              'تعذر فتح قفل الهاتف أو تم الإلغاء.',
                              'Phone unlock was unavailable or cancelled.',
                            );
                          }
                        });
                      }
                    },
            ),
            Text(
              c.t(
                'إذا نسيت رمز السائق، اطلب من المسؤول إعادة تعيينه.',
                'If you forget your driver PIN, ask the administrator to reset it.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsHome extends StatelessWidget {
  final AppController c;
  const SettingsHome({super.key, required this.c});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      heading(c.t('للركاب', 'For passengers')),
      for (final line in [
        c.t(
          'مباشر (برتقالي): أرسل السائق موقعه خلال آخر دقيقتين.',
          'Live (amber): the driver sent their location in the last 2 minutes.',
        ),
        c.t(
          'آخر ظهور (رمادي): آخر مكان معروف للسيارة. قد لا تكون تعمل الآن، فاتصل بالسائق للتأكد.',
          'Last seen (grey): where the van was last known. It may not be running now, so call the driver to check.',
        ),
        c.t(
          'طلب مقعد يجهّز رسالة واتساب للسائق. هذا طلب وليس حجزاً: انتظر تأكيد السائق.',
          'Request seats prepares a WhatsApp message to the driver. It is a request, not a booking: wait for the driver to confirm.',
        ),
        c.t(
          'اسحب الصفحة الرئيسية للأسفل لتحديثها. طلباتك محفوظة على هذا الهاتف فقط.',
          'Pull down on Home to refresh. Your requests are saved on this phone only.',
        ),
      ])
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(line)),
      heading(c.t('للسائقين', 'For drivers')),
      for (final line in [
        c.t(
          'ابدأ الدوام واسمح باستخدام الموقع "طوال الوقت". تظهر علامة الموقع أو إشعار أثناء المشاركة. أوقف المشاركة عند الانتهاء.',
          'Start your shift and allow location "All the time". A location indicator or notification appears while sharing. Stop sharing when you finish.',
        ),
        c.t(
          'قد يتوقف التتبع إذا أغلقت التطبيق بالقوة أو ألغيت الإذن. لا ننشر المواقع القديمة كتحديث مباشر.',
          'Force-stopping the app or removing the permission can stop tracking. Old locations are never shown as live.',
        ),
      ])
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(line)),
      const SizedBox(height: 24),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => OwnerPortal(c: c))),
          child: Text(c.t('دخول المالك', 'Owner sign-in')),
        ),
      ),
    ],
  );
}

class EditDriver extends StatefulWidget {
  final AppController c;
  const EditDriver({super.key, required this.c});
  @override
  State<EditDriver> createState() => _EditDriverState();
}

class _EditDriverState extends State<EditDriver> {
  late final ar = TextEditingController(text: widget.c.owner?.name(true)),
      en = TextEditingController(text: widget.c.owner?.name(false)),
      phone = TextEditingController(text: widget.c.owner?.phone);
  String error = '';
  @override
  void dispose() {
    ar.dispose();
    en.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return AlertDialog(
      title: Text(c.t('بيانات السائق', 'Driver profile')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ar,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: c.t('الاسم بالعربية', 'Arabic name'),
              ),
            ),
            TextField(
              controller: en,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: c.t('الاسم بالإنجليزية', 'English name'),
              ),
            ),
            TextField(
              controller: phone,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: c.t('رقم الهاتف', 'Phone number'),
              ),
            ),
            if (error.isNotEmpty) Text(error),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(c.t('إلغاء', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (ar.text.trim().isEmpty ||
                en.text.trim().isEmpty ||
                phoneDigits(phone.text) == null) {
              setState(
                () => error = c.t(
                  'تحقق من الأسماء ورقم الهاتف.',
                  'Check the names and phone number.',
                ),
              );
              return;
            }
            c.update({
              'nameAr': ar.text.trim(),
              'nameEn': en.text.trim(),
              'phone': '+${phoneDigits(phone.text)}',
            });
            Navigator.pop(context);
          },
          child: Text(c.t('حفظ', 'Save')),
        ),
      ],
    );
  }
}

class OwnerPortal extends StatefulWidget {
  final AppController c;
  const OwnerPortal({super.key, required this.c});
  @override
  State<OwnerPortal> createState() => _OwnerPortalState();
}

class _OwnerPortalState extends State<OwnerPortal> {
  final pin = TextEditingController();
  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(c.t('بوابة المسؤول', 'Owner portal'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!c.adminAuthenticated) ...[
              Text(
                c.t(
                  'أدخل رمز المسؤول الخاص. رموز السائقين لا تمنح صلاحيات الإدارة.',
                  'Enter the private owner code. Driver PINs do not grant administration.',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pin,
                obscureText: true,
                textDirection: TextDirection.ltr,
                maxLength: 12,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: c.t('رمز المسؤول', 'Owner code'),
                ),
              ),
              FilledButton(
                onPressed: c.busy
                    ? null
                    : () async {
                        await c.loginAdmin(pin.text);
                        pin.clear();
                      },
                child: Text(c.t('دخول المسؤول', 'Owner sign-in')),
              ),
              if (c.error.isNotEmpty)
                Text(
                  c.error == 'invalid_code'
                      ? c.t(
                          'تحقق من رمز المسؤول الخاص.',
                          'Check the private owner code.',
                        )
                      : errorMessage(c, c.error),
                ),
            ] else ...[
              TextButton.icon(
                onPressed: c.logoutAdmin,
                icon: const Icon(Icons.logout),
                label: Text(c.t('تسجيل خروج المسؤول', 'Owner sign-out')),
              ),
              SwitchListTile(
                title: Text(c.t('معاينة تجريبية خاصة', 'Private demo preview')),
                subtitle: Text(
                  c.t(
                    'لا تُنشر المواقع التجريبية للركاب.',
                    'Demo locations are never published to passengers.',
                  ),
                ),
                value: c.demo,
                onChanged: c.setDemo,
              ),
              if (c.demo) ...[
                Slider(
                  value: c.demoProgress,
                  max: 100,
                  onChanged: c.setDemoProgress,
                ),
                RouteDrawing(c: c, reports: c.visibleReports),
              ],
              heading(c.t('السائقون المسجلون', 'Driver roster')),
              for (final d in c.roster)
                ListTile(
                  title: Text(d.name(c.ar)),
                  subtitle: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(d.phone),
                  ),
                ),
              Text(
                c.t(
                  'الرموز السرية لا تُعرض. استعادة بيانات الاعتماد عبر إجراءات المسؤول الآمنة الحالية.',
                  'Secret codes are not displayed. Credential recovery uses the existing secure owner procedure.',
                ),
              ),
              OutlinedButton(
                onPressed: () => openLink(
                  context,
                  Uri.parse(
                    'https://uthmans.github.io/fordat-kufr-malik/#/admin',
                  ),
                ),
                child: Text(
                  c.t('فتح أدوات المسؤول الحالية', 'Open existing owner tools'),
                ),
              ),
              heading(c.t('أرشيف هذا الهاتف', 'Archives on this phone')),
              for (final trip in c.archives)
                ListTile(
                  title: Text(
                    '${trip['driverId']} · ${trip['passengersCount']} ${c.t('ركاب', 'passengers')}',
                  ),
                  subtitle: Text(stamp(trip['timestamp'] as int, epoch())),
                  trailing: IconButton(
                    tooltip: c.t('حذف', 'Delete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final id = trip['id'] as String;
                      final yes = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(
                            c.t(
                              'حذف الرحلة نهائياً؟',
                              'Permanently delete this trip?',
                            ),
                          ),
                          content: Text(
                            c.t(
                              'لن تتأثر الرحلات الأخرى.',
                              'Other trips will remain.',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text(c.t('إلغاء', 'Cancel')),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(c.t('حذف', 'Delete')),
                            ),
                          ],
                        ),
                      );
                      if (yes == true) await c.deleteArchives({id});
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
