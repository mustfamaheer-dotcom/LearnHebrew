import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/admin_command_repository.dart';
import '../widgets/admin_glass_sheet.dart';

/// Full-parity **Liquid Glass** Packages & Promo Coupons CRUD Manager
/// mirroring `frontend/src/components/admin/PackagesManagementTab.tsx`.
class AdminPackagesCouponsScreen extends ConsumerStatefulWidget {
  const AdminPackagesCouponsScreen({super.key});

  @override
  ConsumerState<AdminPackagesCouponsScreen> createState() =>
      _AdminPackagesCouponsScreenState();
}

class _AdminPackagesCouponsScreenState
    extends ConsumerState<AdminPackagesCouponsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  static const _pkgKey = (endpoint: ApiEndpoints.packages, wrapKey: 'packages');
  static const _couponKey = (
    endpoint: ApiEndpoints.couponsAll,
    wrapKey: 'coupons',
  );

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _refreshPackages() {
    ref.invalidate(adminEndpointListProvider(_pkgKey));
    ref.invalidate(adminOverviewProvider);
  }

  void _refreshCoupons() {
    ref.invalidate(adminEndpointListProvider(_couponKey));
  }

  void _openPackageEditorSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(
      text: (existing?['name'] ?? '').toString(),
    );
    final nameHeCtrl = TextEditingController(
      text: (existing?['nameHe'] ?? '').toString(),
    );
    final descCtrl = TextEditingController(
      text: (existing?['description'] ?? '').toString(),
    );
    final lessonsCtrl = TextEditingController(
      text: '${existing?['totalLessons'] ?? existing?['lessonsCount'] ?? 8}',
    );
    final validityCtrl = TextEditingController(
      text: '${existing?['validityDays'] ?? 30}',
    );
    final priceCtrl = TextEditingController(
      text: '${existing?['price'] ?? 199}',
    );
    final origPriceCtrl = TextEditingController(
      text: existing?['originalPrice'] != null
          ? '${existing!['originalPrice']}'
          : '',
    );
    String currency = (existing?['currency'] ?? 'ILS').toString() == 'USD'
        ? 'USD'
        : 'ILS';
    bool isPopular = existing?['isPopular'] == true;
    bool onSale = existing?['onSale'] == true;
    bool isActive = existing?['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit Package' : 'Create Package',
      subtitle: 'Lesson bundle pricing & validity',
      icon: Icons.inventory_2_rounded,
      accentColor: const Color(0xFFD4AF37),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Package Name (EN)'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: nameHeCtrl,
              decoration: const InputDecoration(
                labelText: 'Package Name (HE, optional)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: lessonsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total Lessons',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: validityCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Validity (Days)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Price'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: origPriceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Original Price (opt)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('ILS (₪)'),
                  selected: currency == 'ILS',
                  onSelected: (_) => setModalState(() => currency = 'ILS'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('USD (\$)'),
                  selected: currency == 'USD',
                  onSelected: (_) => setModalState(() => currency = 'USD'),
                ),
              ],
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Popular Badge'),
              value: isPopular,
              onChanged: (v) => setModalState(() => isPopular = v),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('On Sale'),
              value: onSale,
              onChanged: (v) => setModalState(() => onSale = v),
            ),
            if (isEdit)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: isActive,
                onChanged: (v) => setModalState(() => isActive = v),
              ),
            const SizedBox(height: EngrewSpacing.md),
            EngrewButton(
              label: isEdit ? 'Save Package' : 'Create Package',
              icon: isEdit ? Icons.save_rounded : Icons.add_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  'name': nameCtrl.text.trim(),
                  if (nameHeCtrl.text.trim().isNotEmpty)
                    'nameHe': nameHeCtrl.text.trim(),
                  if (descCtrl.text.trim().isNotEmpty)
                    'description': descCtrl.text.trim(),
                  'totalLessons': int.tryParse(lessonsCtrl.text.trim()) ?? 8,
                  'validityDays': int.tryParse(validityCtrl.text.trim()) ?? 30,
                  'price': double.tryParse(priceCtrl.text.trim()) ?? 0,
                  'originalPrice': origPriceCtrl.text.trim().isEmpty
                      ? null
                      : double.tryParse(origPriceCtrl.text.trim()),
                  'currency': currency,
                  'isPopular': isPopular,
                  'onSale': onSale,
                  if (isEdit) 'isActive': isActive,
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updatePackage('${existing['id']}', payload);
                  } else {
                    await repo.createPackage(payload);
                  }
                  _refreshPackages();
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(isEdit ? 'Package updated!' : 'Package created!');
                } on AppFailure catch (e) {
                  setModalState(() => saving = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateCouponSheet() {
    final codeCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '15');
    final maxUsesCtrl = TextEditingController(text: '100');
    final minSpendCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String discountType = 'PERCENT';
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Create Promo Coupon',
      subtitle: 'Discount code for package checkout',
      icon: Icons.local_offer_rounded,
      accentColor: EngrewColors.olive500,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Coupon Code (e.g. WELCOME15)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Percent (%)'),
                  selected: discountType == 'PERCENT',
                  onSelected: (_) =>
                      setModalState(() => discountType = 'PERCENT'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Fixed Amount'),
                  selected: discountType == 'FIXED',
                  onSelected: (_) =>
                      setModalState(() => discountType = 'FIXED'),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: valueCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: discountType == 'PERCENT'
                          ? 'Discount %'
                          : 'Discount Amount',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: maxUsesCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Uses'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: minSpendCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Min Spend (optional)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Create Coupon',
              icon: Icons.add_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                final val = double.tryParse(valueCtrl.text.trim()) ?? 0;
                if (codeCtrl.text.trim().isEmpty || val <= 0) return;
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .createCoupon(
                        code: codeCtrl.text,
                        discountType: discountType,
                        discountValue: val,
                        maxUses: int.tryParse(maxUsesCtrl.text.trim()),
                        minSpend: double.tryParse(minSpendCtrl.text.trim()),
                        description: descCtrl.text,
                      );
                  _refreshCoupons();
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Coupon created!');
                } on AppFailure catch (e) {
                  setModalState(() => saving = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final packagesAsync = ref.watch(adminEndpointListProvider(_pkgKey));
    final couponsAsync = ref.watch(adminEndpointListProvider(_couponKey));

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Packages & Coupons'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.sm),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () {
                if (_tabCtrl.index == 0) {
                  _openPackageEditorSheet();
                } else {
                  _openCreateCouponSheet();
                }
              },
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('New'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Packages'),
            Tab(text: 'Coupons'),
          ],
        ),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // Tab 1: Packages CRUD
                RefreshIndicator(
                  onRefresh: () async => _refreshPackages(),
                  child: packagesAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text(e.toString())),
                    data: (items) {
                      if (items.isEmpty) {
                        return const Center(
                          child: Text('No packages configured yet.'),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          EngrewSpacing.lg,
                          EngrewSpacing.md,
                          EngrewSpacing.lg,
                          132,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: EngrewSpacing.sm),
                        itemBuilder: (_, i) {
                          final p = items[i];
                          final id = '${p['id']}';
                          final isActive = p['isActive'] != false;
                          final currency = (p['currency'] ?? 'ILS').toString();
                          final sym = currency == 'USD' ? '\$' : '₪';
                          return LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 22,
                            padding: const EdgeInsets.all(EngrewSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(13),
                                        color: const Color(0xFFD4AF37)
                                            .withValues(alpha: 0.16),
                                      ),
                                      child: const Icon(
                                        Icons.inventory_2_rounded,
                                        color: Color(0xFFD4AF37),
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  '${p['name'] ?? 'Package'}',
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                              ),
                                              if (p['isPopular'] == true) ...[
                                                const SizedBox(width: 6),
                                                const Icon(
                                                  Icons.star_rounded,
                                                  size: 16,
                                                  color: Color(0xFFD4AF37),
                                                ),
                                              ],
                                            ],
                                          ),
                                          Text(
                                            '${p['totalLessons'] ?? p['lessonsCount'] ?? 0} lessons · ${p['validityDays'] ?? 30} days',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: EngrewColors.mutedText(
                                                    theme.brightness,
                                                  ),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '$sym${p['price'] ?? 0}',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: EngrewColors.goldText(
                                              theme.brightness,
                                            ),
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () =>
                                          _openPackageEditorSheet(existing: p),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Edit'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () async {
                                        try {
                                          await ref
                                              .read(
                                                adminCommandRepositoryProvider,
                                              )
                                              .updatePackage(id, {
                                                'isActive': !isActive,
                                              });
                                          _refreshPackages();
                                        } on AppFailure catch (e) {
                                          _showSnack(e.message);
                                        }
                                      },
                                      icon: Icon(
                                        isActive
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        isActive ? 'Deactivate' : 'Activate',
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Color(0xFFEF4444),
                                        size: 20,
                                      ),
                                      onPressed: () async {
                                        final ok =
                                            await showEngrewGlassConfirmDialog(
                                              context: context,
                                              title: 'Delete Package?',
                                              message:
                                                  'Deactivate "${p['name']}" from the catalog?',
                                              confirmLabel: 'Delete',
                                              cancelLabel: 'Cancel',
                                              icon: Icons.delete_rounded,
                                              isDestructive: true,
                                            );
                                        if (ok != true) return;
                                        try {
                                          await ref
                                              .read(
                                                adminCommandRepositoryProvider,
                                              )
                                              .deletePackage(id);
                                          _refreshPackages();
                                          _showSnack('Package removed.');
                                        } on AppFailure catch (e) {
                                          _showSnack(e.message);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // Tab 2: Coupons CRUD
                RefreshIndicator(
                  onRefresh: () async => _refreshCoupons(),
                  child: couponsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text(e.toString())),
                    data: (items) {
                      if (items.isEmpty) {
                        return const Center(
                          child: Text('No coupons created yet.'),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          EngrewSpacing.lg,
                          EngrewSpacing.md,
                          EngrewSpacing.lg,
                          132,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: EngrewSpacing.sm),
                        itemBuilder: (_, i) {
                          final c = items[i];
                          final id = '${c['id']}';
                          final code = '${c['code'] ?? ''}';
                          final type = (c['discountType'] ?? 'PERCENT')
                              .toString();
                          final val =
                              c['discountValue'] ?? c['discountPercent'] ?? 0;
                          final badge = type == 'FIXED' ? '-$val' : '$val% OFF';
                          final used = c['usedCount'] ?? 0;
                          final max = c['maxUses'];
                          return LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 20,
                            padding: const EdgeInsets.symmetric(
                              horizontal: EngrewSpacing.md,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(13),
                                    color: EngrewColors.olive500.withValues(
                                      alpha: 0.16,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.local_offer_rounded,
                                    color: EngrewColors.olive500,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        code,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.6,
                                            ),
                                      ),
                                      Text(
                                        '$badge · Used $used${max != null ? '/$max' : ''}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: EngrewColors.mutedText(
                                                theme.brightness,
                                              ),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy Code',
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: code),
                                    );
                                    _showSnack('Copied "$code"');
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Color(0xFFEF4444),
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    final ok =
                                        await showEngrewGlassConfirmDialog(
                                          context: context,
                                          title: 'Delete Coupon?',
                                          message: 'Remove promo code "$code"?',
                                          confirmLabel: 'Delete',
                                          cancelLabel: 'Cancel',
                                          icon: Icons.delete_rounded,
                                          isDestructive: true,
                                        );
                                    if (ok != true) return;
                                    try {
                                      await ref
                                          .read(adminCommandRepositoryProvider)
                                          .deleteCoupon(id);
                                      _refreshCoupons();
                                      _showSnack('Coupon deleted.');
                                    } on AppFailure catch (e) {
                                      _showSnack(e.message);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
