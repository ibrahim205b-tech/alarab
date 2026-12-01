// يلتقط صور الهوية الجديدة (سماوي). لا يعمل في CI.
// التشغيل: RCAP=1 flutter test --update-goldens test/redesign_capture_test.dart
import 'dart:io';

import 'package:alarab/app.dart';
import 'package:alarab/core/widgets.dart';
import 'package:alarab/data/db.dart';
import 'package:alarab/data/models.dart';
import 'package:alarab/data/repos/debts_repo.dart';
import 'package:alarab/data/repos/lines_repo.dart';
import 'package:alarab/data/repos/products_repo.dart';
import 'package:alarab/data/repos/repairs_repo.dart';
import 'package:alarab/data/repos/sales_repo.dart';
import 'package:alarab/data/repos/settings_repo.dart';
import 'package:alarab/data/repos/users_repo.dart';
import 'package:alarab/services/license.dart';
import 'package:alarab/services/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final on = Platform.environment['RCAP'] == '1';

Future<void> _fonts() async {
  final t = FontLoader('Tajawal');
  for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    t.addFont(rootBundle.load('assets/fonts/Tajawal-$w.ttf'));
  }
  await t.load();
  final f = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
}

Product _p(String name, int cat, int cost, int price, {String brand = '', String model = '', String storage = '', int min = 1}) =>
    Product(id: 0, name: name, categoryId: cat, brand: brand, model: model, storage: storage, cost: cost, price: price, minQty: min);

Future<void> _seed() async {
  await SettingsRepo.instance.setMany({'shop_name': 'محل النور للموبايلات', 'shop_phone': '0770 000 0000', 'shop_address': 'بغداد'});
  final a = await UsersRepo.create('المدير', '1234', 'admin');
  Session.instance.login(a);
  final cats = await ProductsRepo.categories();
  int c(String i) => cats.firstWhere((x) => x.icon == i, orElse: () => cats.first).id;
  final ids = <int>[];
  for (final p in [
    _p('iPhone 13 128GB', c('phone'), 720000, 790000, brand: 'Apple', model: 'iPhone 13', storage: '128GB'),
    _p('Galaxy A15', c('phone'), 190000, 215000, brand: 'Samsung', model: 'A15'),
    _p('سماعة بلوتوث JBL', c('headphones'), 25000, 40000),
    _p('شاحن سامسونج 25W', c('charger'), 9000, 15000, min: 3),
    _p('لاصقة 9D سامسونج A12', c('shield'), 1000, 5000),
  ]) {
    ids.add(await ProductsRepo.create(p, 12));
  }
  for (final s in [('ريد ١٥', 15000), ('يوز ١٠', 10000), ('كفو ٥', 5000)]) {
    await LinesRepo.addSimpleService(s.$1, s.$2);
  }
  await SalesRepo.checkout(cart: [CartLine((await ProductsRepo.byId(ids[0]))!), CartLine((await ProductsRepo.byId(ids[2]))!)]);
  await SalesRepo.checkout(cart: [CartLine((await ProductsRepo.byId(ids[3]))!, qty: 2)]);
  final r = await RepairsRepo.create(const Repair(id: 0, number: 0, customerName: 'مصطفى', customerPhone: '07801112233', deviceBrand: 'Apple', deviceModel: 'iPhone 11', issue: 'تبديل شاشة', estimatedCost: 65000, deposit: 20000, receivedAt: 0));
  await RepairsRepo.setStatus(r, RepairStatus.ready);
  final d = await DebtsRepo.add(name: 'أبو حسين', phone: '07709998877', type: 'بيع آجل', amount: 150000);
  await DebtsRepo.pay(d, 50000);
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

  Future<void> settle(WidgetTester t, [int n = 7]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 380));
    }
  }

  Future<void> tapNav(WidgetTester t, String label) async {
    final f = find.text(label);
    if (f.evaluate().isEmpty) return;
    await t.tap(f.last, warnIfMissed: false);
    await settle(t, 5);
  }

  testWidgets('redesign screens', (t) async {
    t.view.physicalSize = const Size(1080, 2100);
    t.view.devicePixelRatio = 2.4;
    addTearDown(t.view.reset);
    await t.pumpWidget(const AlarabApp());
    await settle(t, 8);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/redesign/dashboard.png'));
    await tapNav(t, 'البيع');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/redesign/pos.png'));
    await tapNav(t, 'الخطوط');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/redesign/lines.png'));
    await tapNav(t, 'الصيانة');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/redesign/repairs.png'));
  }, skip: !on);
}
