import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/repos/insights_repo.dart';
import '../../services/contact.dart';
import '../../services/session.dart';

/// مركز الذكاء — البرنامج يراقب بياناتك ويعطيك تنبيهات تدفعك لقرار يربّحك
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مركز الذكاء')),
      body: DataView<InsightsData>(
        load: InsightsRepo.load,
        builder: (context, d) {
          final shop = SessionHello();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              shop,
              const SizedBox(height: 14),
              if (d.alertCount == 0 && d.top.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: EmptyState(
                    icon: Icons.verified_rounded,
                    title: 'كل شي ممتاز 👌',
                    message: 'لا توجد تنبيهات حالياً. استمر باستعمال البرنامج وراح تظهر هنا رؤى تساعدك.',
                  ),
                ),

              // ديون متأخرة
              if (d.overdue.isNotEmpty) ...[
                _Head('ديون متأخرة', Icons.running_with_errors_rounded, AppColors.danger, '${d.overdue.length}'),
                for (var i = 0; i < d.overdue.length; i++) _OverdueTile(item: d.overdue[i]).stagger(i),
                const SizedBox(height: 8),
              ],

              // بضاعة راكدة
              if (d.dead.isNotEmpty) ...[
                _Head('بضاعة راكدة', Icons.inventory_2_rounded, AppColors.warning, '${d.dead.length}'),
                _HintLine('بضاعة بالمخزن ما انباعت من مدة — فلوسك مجمّدة بيها. فكّر تنزّل سعرها أو تصفّيها.'),
                for (var i = 0; i < d.dead.length; i++) _DeadTile(item: d.dead[i]).stagger(i),
                const SizedBox(height: 8),
              ],

              // ربح ضعيف
              if (d.weak.isNotEmpty) ...[
                _Head('ربح ضعيف', Icons.trending_down_rounded, const Color(0xFFF97316), '${d.weak.length}'),
                _HintLine('هذي المنتجات ربحها قليل مقارنة بسعرها. فكّر تعدّل سعرها أو كلفة شرائها.'),
                for (var i = 0; i < d.weak.length; i++) _WeakTile(item: d.weak[i]).stagger(i),
                const SizedBox(height: 8),
              ],

              // نجم المبيعات
              if (d.top.isNotEmpty) ...[
                _Head('نجوم المبيعات', Icons.local_fire_department_rounded, AppColors.success, 'آخر ٣٠ يوم'),
                _HintLine('الأكثر طلباً عندك — خلّيك مكدّس منها حتى ما تنقطع.'),
                AppCard(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                  child: Column(children: [
                    for (var i = 0; i < d.top.length; i++) _TopRow(rank: i + 1, item: d.top[i], last: i == d.top.length - 1),
                  ]),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// ترويسة قسم مع شارة عدد
class _Head extends StatelessWidget {
  final String title, badge;
  final IconData icon;
  final Color color;
  const _Head(this.title, this.icon, this.color, this.badge);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
        child: Row(children: [
          IconBadge(icon: icon, color: color, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          Pill(badge, color: color),
        ]),
      );
}

class _HintLine extends StatelessWidget {
  final String text;
  const _HintLine(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
        child: Text(text, style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 13, height: 1.5)),
      );
}

class _OverdueTile extends StatelessWidget {
  final OverdueDebt item;
  const _OverdueTile({required this.item});
  @override
  Widget build(BuildContext context) {
    final d = item.debt;
    final hasPhone = Contact.valid(d.customerPhone);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconBadge(icon: Icons.person_rounded, color: AppColors.danger, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.customerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('متأخر منذ ${item.days} يوم • ${d.debtType}',
                    style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(d.remaining), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.danger)),
              Text('المتبقي', style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 11)),
            ]),
          ]),
          if (hasPhone) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366).withValues(alpha: .16), foregroundColor: const Color(0xFF128C7E)),
                  onPressed: () => Contact.whatsapp(d.customerPhone,
                      'مرحباً ${d.customerName}\nهذا تذكير ودّي بخصوص مبلغ ${money(d.remaining)} المتبقي عليكم (${d.debtType}).\nنشكر تعاونكم 🌿'),
                  icon: const Icon(Icons.chat_rounded, size: 20),
                  label: const Text('تذكير واتساب'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => Contact.call(d.customerPhone),
                icon: const Icon(Icons.phone_rounded, size: 20),
                label: const Text('اتصال'),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _DeadTile extends StatelessWidget {
  final DeadItem item;
  const _DeadTile({required this.item});
  @override
  Widget build(BuildContext context) {
    final p = item.product;
    final never = item.lastSoldMs == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          IconBadge(icon: Icons.hourglass_bottom_rounded, color: AppColors.warning, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(never ? 'لم تُبع أبداً • بالمخزن ${p.qty}' : 'آخر بيعة قبل ${item.days} يوم • بالمخزن ${p.qty}',
                  style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12.5)),
            ]),
          ),
          if (item.tiedUp > 0)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(item.tiedUp), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.warning)),
              Text('مجمّد', style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 11)),
            ]),
        ]),
      ),
    );
  }
}

class _WeakTile extends StatelessWidget {
  final WeakItem item;
  const _WeakTile({required this.item});
  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          IconBadge(icon: Icons.percent_rounded, color: const Color(0xFFF97316), size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('الربح ${money(p.profit)} للقطعة • الشراء ${money(p.cost)} • البيع ${money(p.price)}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: const Color(0xFFF97316).withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
            child: Text('${item.marginPct}٪', style: const TextStyle(color: Color(0xFFF97316), fontWeight: FontWeight.w800, fontSize: 15)),
          ),
        ]),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  final int rank;
  final TopItem item;
  final bool last;
  const _TopRow({required this.rank, required this.item, required this.last});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: context.cs.outline.withValues(alpha: .3))),
        ),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (rank == 1 ? AppColors.gold : AppColors.success).withValues(alpha: .16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text('$rank', style: TextStyle(fontWeight: FontWeight.w800, color: rank == 1 ? AppColors.gold : AppColors.success)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
          Text('${item.qty} قطعة', style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          Text(money(item.total), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.success)),
        ]),
      );
}

/// سطر ترحيبي بسيط أعلى الشاشة
class SessionHello extends StatelessWidget {
  const SessionHello({super.key});
  @override
  Widget build(BuildContext context) {
    final name = Session.instance.user?.name ?? '';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF2A2416), Color(0xFF14110A)],
        ),
        border: Border.all(color: AppColors.gold.withValues(alpha: .3)),
      ),
      child: Row(children: [
        const IconBadge(icon: Icons.auto_awesome_rounded, color: AppColors.gold, size: 46),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('أهلاً $name', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('هذي نظرة ذكية على محلك — راجعها كل يوم تربح أكثر.',
                style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12.5, height: 1.4)),
          ]),
        ),
      ]),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -.1, end: 0);
  }
}
