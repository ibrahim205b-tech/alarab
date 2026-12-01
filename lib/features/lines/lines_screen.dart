import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repos/lines_repo.dart';
import '../../data/repos/reports_repo.dart';
import '../../data/repos/sales_repo.dart';
import '../../services/session.dart';
import '../invoices/receipt_actions.dart';
import 'line_sale_sheet.dart';

class LinesScreen extends StatefulWidget {
  const LinesScreen({super.key});
  @override
  State<LinesScreen> createState() => _LinesScreenState();
}

class _LinesScreenState extends State<LinesScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'line-fab',
        onPressed: () => showLineSaleSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة خط مباع'),
      ).animate().scaleXY(begin: 0, end: 1, delay: 200.ms, curve: Curves.easeOutBack),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: context.cs.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.cs.outline.withValues(alpha: .5)),
            ),
            child: TabBar(
              controller: _tabs,
              tabs: const [
                Tab(height: 46, child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.widgets_rounded, size: 20), SizedBox(width: 8), Text('الخدمات')])),
                Tab(height: 46, child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.receipt_rounded, size: 20), SizedBox(width: 8), Text('الخطوط المباعة')])),
              ],
            ),
          ),
        ),
        Expanded(
          child: TabBarView(controller: _tabs, children: const [_ServicesTab(), _SoldTab()]),
        ),
      ]),
    );
  }
}

// =====================================================================
// الواجهة الأولى: الخدمات
// =====================================================================

class _ServicesTab extends StatelessWidget {
  const _ServicesTab();

  @override
  Widget build(BuildContext context) {
    return DataView<(List<Service>, List<LineSale>)>(
      load: () async {
        final today = await ReportsRepo.shiftStart();
        return (
          await LinesRepo.services(activeOnly: true),
          await LinesRepo.sales(from: today),
        );
      },
      builder: (context, d) {
        final (services, todaySales) = d;
        final todayTotal = todaySales.fold<int>(0, (s, e) => s + e.amount);
        final soldCount = <int, int>{};
        for (final s in todaySales) {
          if (s.serviceId != null) soldCount[s.serviceId!] = (soldCount[s.serviceId!] ?? 0) + 1;
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            _TodayBanner(count: todaySales.length, total: todayTotal),
            const SizedBox(height: 16),
            Row(children: [
              const Expanded(child: SectionTitle('الخدمات', subtitle: 'اضغط خدمة لبيعها مباشرة')),
              FilledButton.tonalIcon(
                onPressed: () => showAddServiceSheet(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('إضافة خدمة'),
              ),
            ]),
            const SizedBox(height: 12),
            if (services.isEmpty)
              const EmptyState(
                icon: Icons.sim_card_alert_rounded,
                title: 'لا توجد خدمات بعد',
                message: 'اضغط "إضافة خدمة" لإضافة أول خدمة مثل ريد ١٥ وسعرها',
              )
            else
              LayoutBuilder(builder: (c, cons) {
                const gap = 12.0;
                final cols = cons.maxWidth > 560 ? 3 : 2;
                final w = (cons.maxWidth - (cols - 1) * gap) / cols;
                return Wrap(spacing: gap, runSpacing: gap, children: [
                  for (var i = 0; i < services.length; i++)
                    SizedBox(
                      width: w,
                      child: _ServiceCard(service: services[i], soldToday: soldCount[services[i].id] ?? 0).stagger(i),
                    ),
                ]);
              }),
          ],
        );
      },
    );
  }
}

/// بطاقة خدمة واحدة — ضغطة = بيع مباشر
class _ServiceCard extends StatelessWidget {
  final Service service;
  final int soldToday;
  const _ServiceCard({required this.service, required this.soldToday});

  @override
  Widget build(BuildContext context) {
    const color = AppColors.gold;
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => showLineSaleSheet(context, service: service),
      onLongPress: () => showAddServiceSheet(context, edit: service),
      borderColor: color.withValues(alpha: .3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconBadge(icon: Icons.sim_card_rounded, color: color, size: 42),
          const Spacer(),
          if (soldToday > 0) Pill('$soldToday', color: color, icon: Icons.trending_up_rounded),
        ]),
        const SizedBox(height: 12),
        Text(service.name, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, height: 1.25)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(money(service.price), style: const TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

/// نافذة بسيطة لإضافة/تعديل خدمة: الاسم + السعر فقط
Future<void> showAddServiceSheet(BuildContext context, {Service? edit}) async {
  if (!await AdminGate.require(context, reason: 'إضافة أو تعديل الخدمات للمدير فقط')) return;
  if (!context.mounted) return;
  await showAppSheet(context, _AddServiceSheet(edit: edit), maxWidth: 480);
}

class _AddServiceSheet extends StatefulWidget {
  final Service? edit;
  const _AddServiceSheet({this.edit});
  @override
  State<_AddServiceSheet> createState() => _AddServiceSheetState();
}

class _AddServiceSheetState extends State<_AddServiceSheet> {
  late final _name = TextEditingController(text: widget.edit?.name ?? '');
  late final _price = TextEditingController(text: widget.edit == null ? '' : numFmt(widget.edit!.price));
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final price = parseMoney(_price.text);
    if (name.isEmpty) {
      toast(context, 'اكتب اسم الخدمة', error: true);
      return;
    }
    if (price <= 0) {
      toast(context, 'اكتب سعر الخدمة', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.edit != null) {
        await LinesRepo.updateService(widget.edit!.id, name: name, price: price);
      } else {
        await LinesRepo.addSimpleService(name, price);
      }
      if (mounted) {
        Navigator.pop(context);
        toast(context, widget.edit != null ? 'تم حفظ التعديل' : 'تمت إضافة الخدمة');
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'حذف الخدمة؟', 'لن تظهر عند البيع. الخطوط المباعة سابقاً تبقى محفوظة.', danger: true, ok: 'حذف')) return;
    await LinesRepo.deleteService(widget.edit!.id);
    if (mounted) {
      Navigator.pop(context);
      toast(context, 'تم حذف الخدمة');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: widget.edit != null ? 'تعديل الخدمة' : 'إضافة خدمة',
      icon: Icons.sim_card_rounded,
      actions: [
        if (widget.edit != null)
          IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger)),
      ],
      footer: FilledButton.icon(
        onPressed: _busy ? null : _save,
        icon: _busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
            : const Icon(Icons.check_circle_rounded),
        label: const Text('حفظ'),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('اكتب اسم الخدمة وسعرها فقط — بدون أي تعقيد.',
            style: TextStyle(color: context.cs.onSurfaceVariant)),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofocus: widget.edit == null,
          decoration: const InputDecoration(
            labelText: 'اسم الخدمة',
            hintText: 'مثال: ريد ١٥',
            prefixIcon: Icon(Icons.badge_rounded),
          ),
        ),
        const SizedBox(height: 14),
        MoneyField(controller: _price, label: 'السعر'),
      ]),
    );
  }
}

class _TodayBanner extends StatelessWidget {
  final int count, total;
  const _TodayBanner({required this.count, required this.total});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.primary, AppColors.primaryDeep, Color(0xFF0369A1)],
        ),
        boxShadow: [BoxShadow(color: AppColors.primaryDeep.withValues(alpha: .35), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.cell_tower_rounded, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('مبيعات خطوط الوردية', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
            CountUp(total, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
        ),
        Column(children: [
          CountUp(count, asMoney: false, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
          const Text('خط', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        ]),
      ]),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -.1, end: 0, curve: Curves.easeOutCubic);
  }
}

// =====================================================================
// الواجهة الثانية: الخطوط المباعة
// =====================================================================

enum _Range { today, period, all }

class _SoldTab extends StatefulWidget {
  const _SoldTab();
  @override
  State<_SoldTab> createState() => _SoldTabState();
}

class _SoldTabState extends State<_SoldTab> {
  _Range _range = _Range.today;
  int? _typeId;

  @override
  Widget build(BuildContext context) {
    return DataView<(List<LineSale>, List<LineType>)>(
      reloadKey: '$_range-$_typeId',
      load: () async {
        final types = await LinesRepo.lineTypes();
        List<LineSale> sales;
        switch (_range) {
          case _Range.today:
            sales = await LinesRepo.sales(from: await ReportsRepo.shiftStart(), lineTypeId: _typeId);
          case _Range.period:
            final n = DateTime.now();
            sales = await LinesRepo.sales(from: DateTime(n.year, n.month), lineTypeId: _typeId);
          case _Range.all:
            sales = await LinesRepo.sales(lineTypeId: _typeId);
        }
        return (sales, types);
      },
      builder: (context, d) {
        final (sales, types) = d;
        final total = sales.fold<int>(0, (s, e) => s + e.amount);
        return CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SegmentedButton<_Range>(
                  segments: const [
                    ButtonSegment(value: _Range.today, label: Text('الوردية'), icon: Icon(Icons.today_rounded)),
                    ButtonSegment(value: _Range.period, label: Text('هذا الشهر'), icon: Icon(Icons.calendar_month_rounded)),
                    ButtonSegment(value: _Range.all, label: Text('الكل'), icon: Icon(Icons.all_inclusive_rounded)),
                  ],
                  selected: {_range},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _range = s.first),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    ChoiceChip(label: const Text('كل الأنواع'), selected: _typeId == null, onSelected: (_) => setState(() => _typeId = null)),
                    for (final t in types) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(t.name),
                        selected: _typeId == t.id,
                        selectedColor: Color(t.color).withValues(alpha: .25),
                        avatar: CircleAvatar(backgroundColor: Color(t.color), radius: 5),
                        onSelected: (_) => setState(() => _typeId = t.id),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _MiniStat(label: 'عدد الخطوط', value: '${sales.length}', icon: Icons.sim_card_rounded, color: AppColors.asiacell)),
                  const SizedBox(width: 10),
                  Expanded(child: _MiniStat(label: 'المجموع', value: money(total), icon: Icons.payments_rounded, color: AppColors.success)),
                ]),
              ]),
            ),
          ),
          if (sales.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: Icons.sim_card_outlined, title: 'لا توجد خطوط مباعة', message: 'اضغط "إضافة خط مباع" لتسجيل أول عملية'),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              sliver: SliverList.separated(
                itemCount: sales.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (c, i) {
                  final s = sales[i];
                  final type = types.where((t) => t.id == s.lineTypeId).firstOrNull;
                  return _SoldTile(sale: s, color: Color(type?.color ?? AppColors.asiacell.toARGB32())).stagger(i);
                },
              ),
            ),
        ]);
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          IconBadge(icon: icon, color: color, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12)),
              FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            ]),
          ),
        ]),
      );
}

class _SoldTile extends StatelessWidget {
  final LineSale sale;
  final Color color;
  const _SoldTile({required this.sale, required this.color});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _showDetails(context),
      child: Row(children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [color, color.withValues(alpha: .7)]),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text('#${sale.number}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(sale.serviceName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            if (sale.customerPhone.isNotEmpty)
              Text(sale.customerPhone, style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12.5)),
            Text('${timeStr(DateTime.fromMillisecondsSinceEpoch(sale.createdAt))} • ${dateMs(sale.createdAt)} • ${sale.userName}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 11.5)),
          ]),
        ),
        Text(money(sale.amount), style: TextStyle(fontWeight: FontWeight.w800, color: context.cs.primary, fontSize: 15)),
      ]),
    );
  }

  Future<void> _showDetails(BuildContext context) async {
    final inv = sale.invoiceId == null ? null : await SalesRepo.get(sale.invoiceId!);
    if (!context.mounted) return;
    await showAppSheet(
      context,
      Builder(
        builder: (c) => SheetScaffold(
          title: 'الخط #${sale.number}',
          icon: Icons.sim_card_rounded,
          footer: inv == null ? null : ReceiptButtons(doc: invoicePdf(inv), name: inv.code),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InfoRow('الخدمة', sale.serviceName, icon: Icons.sim_card_rounded),
            InfoRow('المبلغ', money(sale.amount), icon: Icons.payments_rounded, bold: true),
            if (sale.customerPhone.isNotEmpty) InfoRow('الرقم', sale.customerPhone, icon: Icons.phone_rounded),
            InfoRow('الوقت', dateTimeMs(sale.createdAt), icon: Icons.schedule_rounded),
            InfoRow('الموظف', sale.userName, icon: Icons.badge_rounded),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    if (!await AdminGate.require(c, reason: 'تعديل المبيعات للمدير فقط')) return;
                    if (!c.mounted) return;
                    Navigator.pop(c);
                    if (context.mounted) await showLineSaleSheet(context, edit: sale);
                  },
                  icon: Icon(Session.instance.isAdmin ? Icons.edit_rounded : Icons.lock_rounded),
                  label: const Text('تعديل'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () async {
                    if (!await AdminGate.require(c, reason: 'حذف المبيعات للمدير فقط')) return;
                    if (!c.mounted) return;
                    if (!await confirm(c, 'حذف الخط #${sale.number}؟', 'سيتم إلغاء الفاتورة وخصمها من المبيعات', danger: true, ok: 'حذف')) return;
                    await LinesRepo.deleteSale(sale);
                    if (c.mounted) {
                      Navigator.pop(c);
                      toast(c, 'تم حذف الخط');
                    }
                  },
                  icon: const Icon(Icons.delete_rounded),
                  label: const Text('حذف'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
