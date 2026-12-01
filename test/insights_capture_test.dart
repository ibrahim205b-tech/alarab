// يلتقط صورة مركز الذكاء. لا يعمل في CI.
// التشغيل: ICAP=1 flutter test --update-goldens test/insights_capture_test.dart
import 'dart:io';

import 'package:alarab/core/theme.dart';
import 'package:alarab/core/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:alarab/data/db.dart';
import 'package:alarab/data/models.dart';
import 'package:alarab/data/repos/debts_repo.dart';
import 'package:alarab/data/repos/products_repo.dart';
import 'package:alarab/data/repos/sales_repo.dart';
import 'package:alarab/data/repos/settings_repo.dart';
import 'package:alarab/data/repos/users_repo.dart';
import 'package:alarab/features/insights/insights_screen.dart';
import 'package:alarab/services/license.dart';
import 'package:alarab/services/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final on = Platform.environment['ICAP'] == '1';

Future<void> _fonts() async {
  final t = FontLoader('Tajawal');
  for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    t.addFont(rootBundle.load('assets/fonts/Tajawal-$w.ttf'));
  }
  await t.load();
  final f = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
}

Product _p(String name, int cat, int cost, int price, int qty) =>
    Product(id: 0, name: name, categoryId: cat, cost: cost, price: price);

Future<void> _seed() async {
  await SettingsRepo.instance.setMany({'shop_name': 'محل النور للموبايلات'});
  final a = await UsersRepo.create('المدير', '1234', 'admin');
  Session.instance.login(a);
  final cats = await ProductsRepo.categories();
  int c(String i) => cats.firstWhere((x) => x.icon == i, orElse: () => cats.first).id;

  // نجوم المبيعات (تُباع)
  final anker = await ProductsRepo.create(_p('سماعة Anker', c('headphones'), 10000, 15000, 30), 30);
  final iphone = await ProductsRepo.create(_p('iPhone 13 128GB', c('phone'), 720000, 790000, 5), 5);
  // ربح ضعيف
  await ProductsRepo.create(_p('شاحن تجاري', c('charger'), 19000, 20000, 8), 8);
  await ProductsRepo.create(_p('كيبل رخيص', c('charger'), 4600, 5000, 12), 12);
  // بضاعة راكدة (لا تُباع)
  await ProductsRepo.create(_p('كفر آيفون X قديم', c('shield'), 2000, 6000, 14), 14);
  await ProductsRepo.create(_p('لاصقة A12', c('shield'), 1000, 4000, 40), 40);

  // مبيعات حتى يطلع نجوم المبيعات
  for (var i = 0; i < 6; i++) {
    await SalesRepo.checkout(cart: [CartLine((await ProductsRepo.byId(anker))!)]);
  }
  await SalesRepo.checkout(cart: [CartLine((await ProductsRepo.byId(iphone))!)]);

  // دين متأخر (نرجّع تاريخه ٤٠ يوم للخلف)
  final d = await DebtsRepo.add(name: 'أحمد الزبون', phone: '07701234567', type: 'بيع آجل', amount: 120000);
  await AppDb.instance.db.update('debts',
      {'created_at': DateTime.now().subtract(const Duration(days: 40)).millisecondsSinceEpoch},
      where: 'id = ?', whereArgs: [d.id]);
  final d2 = await DebtsRepo.add(name: 'مصطفى', phone: '07809998877', type: 'سلفة', amount: 60000);
  await DebtsRepo.pay(d2, 20000);
  await AppDb.instance.db.update('debts',
      {'created_at': DateTime.now().subtract(const Duration(days: 26)).millisecondsSinceEpoch},
      where: 'id = ?', whereArgs: [d2.id]);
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

  testWidgets('insights screen', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.4;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('ar', 'IQ'),
      supportedLocales: const [Locale('ar', 'IQ'), Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const InsightsScreen(),
    ));
    await settle(t);
    await expectLater(find.byType(InsightsScreen), matchesGoldenFile('goldens/insights/center.png'));
    // لقطة للأسفل (ربح ضعيف + نجوم المبيعات)
    await t.drag(find.byType(Scrollable).first, const Offset(0, -1250));
    await settle(t, 3);
    await expectLater(find.byType(InsightsScreen), matchesGoldenFile('goldens/insights/center2.png'));
  }, skip: !on);
}
