import '../../core/format.dart';
import '../models.dart';
import 'base.dart';

/// صنف راكد: المنتج + كم يوم مرّ على آخر بيعة (أو لم يُبع أبداً)
class DeadItem {
  final Product product;
  final int? lastSoldMs; // null = لم يُبع أبداً
  final int days; // أيام منذ آخر بيعة (أو منذ الإضافة إن لم يُبع)
  const DeadItem(this.product, this.lastSoldMs, this.days);
  int get tiedUp => product.qty * product.cost; // رأس مال مجمّد
}

/// منتج ربحه ضعيف: المنتج + نسبة الربح %
class WeakItem {
  final Product product;
  final int marginPct;
  const WeakItem(this.product, this.marginPct);
}

/// دين متأخر: الدين + كم يوم مرّ عليه
class OverdueDebt {
  final Debt debt;
  final int days;
  const OverdueDebt(this.debt, this.days);
}

/// منتج الأكثر مبيعاً (خلال فترة)
class TopItem {
  final String name;
  final int qty, total;
  const TopItem(this.name, this.qty, this.total);
}

/// كل بيانات مركز الذكاء مجمّعة
class InsightsData {
  final List<DeadItem> dead;
  final List<WeakItem> weak;
  final List<OverdueDebt> overdue;
  final List<TopItem> top;
  const InsightsData(this.dead, this.weak, this.overdue, this.top);
  int get alertCount => dead.length + weak.length + overdue.length;
}

class InsightsRepo {
  static const int _day = 86400000;

  /// بضاعة راكدة: مخزون موجود (qty>0) لم يُبع منذ [days] يوم (أو لم يُبع أبداً)
  static Future<List<DeadItem>> deadStock({int days = 30, int limit = 50}) async {
    final now = nowMs();
    final cutoff = now - days * _day;
    final rows = await db.rawQuery('''
      SELECT p.*, (
        SELECT MAX(i.created_at) FROM invoice_items it
        JOIN invoices i ON i.id = it.invoice_id
        WHERE it.product_id = p.id AND i.type = 'sale' AND i.status = 'active'
      ) AS last_sold
      FROM products p
      WHERE p.qty > 0
    ''');
    final out = <DeadItem>[];
    for (final r in rows) {
      final last = r['last_sold'] == null ? null : (r['last_sold'] as num).toInt();
      if (last != null && last >= cutoff) continue; // تباع حديثاً — ليست راكدة
      final p = Product.fromMap(r);
      final ref = last ?? (p.createdAt == 0 ? now : p.createdAt);
      out.add(DeadItem(p, last, ((now - ref) / _day).floor()));
    }
    // الأقدم أولاً، ثم الأكبر رأس مال
    out.sort((a, b) {
      final d = b.days.compareTo(a.days);
      return d != 0 ? d : b.tiedUp.compareTo(a.tiedUp);
    });
    return out.take(limit).toList();
  }

  /// ربح ضعيف: منتجات بمخزون وسعر وكلفة معروفة ونسبة ربحها أقل من [threshold]%
  static Future<List<WeakItem>> lowMargin({int threshold = 10, int limit = 50}) async {
    final rows = await db.query('products', where: 'qty > 0 AND price > 0 AND cost > 0');
    final out = <WeakItem>[];
    for (final r in rows) {
      final p = Product.fromMap(r);
      final pct = ((p.price - p.cost) * 100 / p.price).round();
      if (pct < threshold) out.add(WeakItem(p, pct));
    }
    out.sort((a, b) => a.marginPct.compareTo(b.marginPct)); // الأضعف أولاً
    return out.take(limit).toList();
  }

  /// ديون متأخرة: ديون مفتوحة مرّ عليها أكثر من [days] يوم بدون تسديد كامل
  static Future<List<OverdueDebt>> overdueDebts({int days = 21, int limit = 50}) async {
    final now = nowMs();
    final cutoff = now - days * _day;
    final rows = await db.query('debts',
        where: "status = 'open' AND paid < amount AND created_at < ?",
        whereArgs: [cutoff], orderBy: 'created_at ASC', limit: limit);
    return rows.map((r) {
      final d = Debt.fromMap(r);
      return OverdueDebt(d, ((now - d.createdAt) / _day).floor());
    }).toList();
  }

  /// الأكثر مبيعاً خلال آخر [days] يوم
  static Future<List<TopItem>> topSellers({int days = 30, int limit = 5}) async {
    final cutoff = nowMs() - days * _day;
    final rows = await db.rawQuery('''
      SELECT it.name AS name, COALESCE(SUM(it.qty),0) AS q, COALESCE(SUM(it.qty * it.price),0) AS t
      FROM invoice_items it
      JOIN invoices i ON i.id = it.invoice_id
      WHERE i.type = 'sale' AND i.status = 'active' AND i.created_at >= ? AND it.product_id IS NOT NULL
      GROUP BY COALESCE(it.product_id, it.name)
      ORDER BY q DESC
      LIMIT ?
    ''', [cutoff, limit]);
    return rows
        .map((r) => TopItem((r['name']?.toString() ?? ''), (r['q'] as num).toInt(), (r['t'] as num).toInt()))
        .where((e) => e.qty > 0)
        .toList();
  }

  static Future<InsightsData> load() async => InsightsData(
        await deadStock(),
        await lowMargin(),
        await overdueDebts(),
        await topSellers(),
      );

  /// عدد التنبيهات فقط (للشارة على لوحة التحكم) — سريع
  static Future<int> alertCount() async {
    final d = await deadStock();
    final w = await lowMargin();
    final o = await overdueDebts();
    return d.length + w.length + o.length;
  }
}
