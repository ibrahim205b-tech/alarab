// يلتقط صور قسم الخطوط الجديد (المبسّط). لا يعمل في CI.
// التشغيل: LCAP=1 flutter test --update-goldens test/lines_capture_test.dart
import 'dart:io';

import 'package:alarab/app.dart';
import 'package:alarab/core/widgets.dart';
import 'package:alarab/data/db.dart';
import 'package:alarab/data/repos/lines_repo.dart';
import 'package:alarab/data/repos/settings_repo.dart';
import 'package:alarab/data/repos/users_repo.dart';
import 'package:alarab/services/license.dart';
import 'package:alarab/services/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final on = Platform.environment['LCAP'] == '1';

Future<void> _fonts() async {
  final t = FontLoader('Tajawal');
  for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    t.addFont(rootBundle.load('assets/fonts/Tajawal-$w.ttf'));
  }
  await t.load();
  final f = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
}

Future<void> _seed() async {
  await SettingsRepo.instance.setMany({'shop_name': 'محل النور للموبايلات'});
  final a = await UsersRepo.create('المدير', '1234', 'admin');
  Session.instance.login(a);
  // خدمات بسيطة: اسم + سعر فقط
  for (final s in [('ريد ١٥', 15000), ('ريد ٢٥', 25000), ('يوز ١٠', 10000), ('يوز ٢٠', 20000), ('كفو ٥', 5000), ('سوبر زين', 12000)]) {
    await LinesRepo.addSimpleService(s.$1, s.$2);
  }
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _fonts();
  });

  setUp(() async {
    Session.instance.logout();
    await AppDb.instance.close();
    await AppDb.instance.open(path: inMemoryDatabasePath);
    await SettingsRepo.instance.load();
    AdminGate.verifier = (pin) async => await UsersRepo.verifyAnyAdmin(pin) != null;
    SharedPreferences.setMockInitialValues({
      'lic_device_id': '7K2M9X4QAB12',
      'lic_trial_used': true,
      'lic_is_trial': false,
      'lic_expiry_ms': DateTime.now().add(const Duration(days: 120)).millisecondsSinceEpoch,
    });
    await LicenseService.instance.init();
    await _seed();
  });
  tearDown(() => AppDb.instance.close());

  Future<void> settle(WidgetTester t, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 380));
    }
  }

  Future<void> snap(WidgetTester t, String name) async {
    await settle(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/lines/$name.png'));
  }

  Future<void> tap(WidgetTester t, String text) async {
    final f = find.text(text);
    if (f.evaluate().isEmpty) return;
    await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 250));
    await t.tap(f.first, warnIfMissed: false);
    await settle(t, 4);
  }

  testWidgets('lines services tab', (t) async {
    t.view.physicalSize = const Size(1080, 2000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(const AlarabApp());
    await settle(t);
    await tap(t, 'الخطوط');
    await snap(t, 'services_tab');
  }, skip: !on);

  testWidgets('add service sheet', (t) async {
    t.view.physicalSize = const Size(1080, 2000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(const AlarabApp());
    await settle(t);
    await tap(t, 'الخطوط');
    await tap(t, 'إضافة خدمة');
    await t.enterText(find.widgetWithText(TextField, 'اسم الخدمة'), 'ريد ١٥');
    await settle(t, 3);
    await snap(t, 'add_service');
  }, skip: !on);

  testWidgets('sell line sheet', (t) async {
    t.view.physicalSize = const Size(1080, 2000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(const AlarabApp());
    await settle(t);
    await tap(t, 'الخطوط');
    await tap(t, 'ريد ٢٥');
    await snap(t, 'sell_line');
  }, skip: !on);
}
