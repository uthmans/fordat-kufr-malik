import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kufr_malik_transit/app_controller.dart';
import 'package:kufr_malik_transit/ui/app.dart';

import 'fixtures.dart';

void main() {
  for (final ar in [true, false]) {
    testWidgets(
      'Passenger screen keeps old drivers visible at phone width, Arabic=$ar',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final c = AppController();
        c.ready = true;
        c.ar = ar;
        c.roster = [fixture()];
        c.reports = [
          report(
            fixture(timestamp: DateTime.now().millisecondsSinceEpoch - 180000),
          ),
        ];
        await tester.pumpWidget(TransitApp(controller: c));
        await tester.pump();
        expect(
          find.text(
            ar
                ? 'آخر ظهور — التوفر غير مؤكد'
                : 'Last seen — availability unconfirmed',
          ),
          findsOneWidget,
        );
        expect(find.text(ar ? 'اتصال' : 'Call'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(ar ? 'السائق' : 'Driver').last);
        await tester.pumpAndSettle();
        expect(
          find.text(ar ? 'دخول السائق' : 'Driver sign-in'),
          findsOneWidget,
        );
        expect(find.text(ar ? 'علاء حمايل' : 'Alaa Hamayel'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        c.dispose();
      },
    );
  }

  testWidgets(
    'route and contact buttons fit at 200% text, More tab is for passengers',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = AppController();
      c.ready = true;
      c.ar = false;
      c.roster = [fixture()];
      c.reports = [
        report(
          fixture(timestamp: DateTime.now().millisecondsSinceEpoch - 180000),
        ),
      ];
      await tester.pumpWidget(TransitApp(controller: c));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Kufr Malik'), findsOneWidget);
      expect(find.text('Ramallah'), findsOneWidget);
      expect(
        find.text(
          'No vans are live right now. Grey markers show where vans were last seen.',
        ),
        findsOneWidget,
      );
      for (final call in tester.widgetList(
        find.widgetWithText(FilledButton, 'Call'),
      )) {
        expect(
          tester.getSize(find.byWidget(call)).height,
          greaterThanOrEqualTo(48),
        );
      }
      await tester.tap(find.text('More').last);
      await tester.pumpAndSettle();
      expect(find.text('For passengers'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Owner sign-in'),
        200,
        scrollable: find.descendant(
          of: find.byType(SettingsHome),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Owner sign-in'), findsOneWidget);
      expect(find.textContaining('Flutter pilot'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
    },
  );

  testWidgets('Arabic route fits at 200% text', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final c = AppController();
    c.ready = true;
    c.ar = true;
    c.roster = [fixture()];
    c.reports = [
      report(
        fixture(timestamp: DateTime.now().millisecondsSinceEpoch - 180000),
      ),
    ];
    await tester.pumpWidget(TransitApp(controller: c));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('كفر مالك'), findsOneWidget);
    expect(find.text('الموقف'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  testWidgets('the cannot-call message shows the number and goes away', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = AppController();
    c.ready = true;
    c.ar = false;
    c.roster = [fixture()];
    await tester.pumpWidget(TransitApp(controller: c));
    await tester.pump();
    final call = find.widgetWithText(FilledButton, 'Call').first;
    await tester.ensureVisible(call);
    await tester.tap(call);
    // The launch attempt fails asynchronously in tests (no platform to open it).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.textContaining('This device can’t place calls.'),
      findsOneWidget,
    );
    expect(find.text('Copy number'), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.textContaining('This device can’t place calls.'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  test('WhatsApp opens through its app link, with an optional message', () {
    expect(
      whatsApp('970599000000').toString(),
      'whatsapp://send?phone=970599000000',
    );
    expect(
      whatsApp('970599000000', 'Hello').toString(),
      'whatsapp://send?phone=970599000000&text=Hello',
    );
  });

  test('times use one 24-hour format and add the date only for older days', () {
    final now = DateTime(2026, 12, 1, 9, 30).millisecondsSinceEpoch;
    expect(
      stamp(DateTime(2026, 12, 1, 8, 5).millisecondsSinceEpoch, now),
      '08:05',
    );
    expect(
      stamp(DateTime(2026, 11, 30, 21, 0).millisecondsSinceEpoch, now),
      '30/11 21:00',
    );
  });
}
