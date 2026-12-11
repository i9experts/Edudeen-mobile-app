import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/models/activity_log/activity_log_model.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/app/modules/seller_activity_log/controllers/seller_activity_log_controller.dart';
import 'package:book_store_app/app/modules/seller_activity_log/widgets/activity_log_tile.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class SellerActivityLogView extends StatelessWidget {
  SellerActivityLogView({super.key});

  final SellerActivityLogController c = Get.put(SellerActivityLogController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarTwo(
        title: 'Activity log',
        actions: [
          Obx(() => IconButton(
                key: const Key('export_csv'),
                tooltip: 'Export CSV',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: c.isExporting.value ? null : c.exportCsv,
                icon: c.isExporting.value
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.file_download_outlined),
              )),
        ],
      ),
      body: Obx(() {
        if (c.isLoading.value && c.logs.isEmpty && c.stats.value == null) {
          return const ListSkeleton(rows: 5, rowHeight: 84);
        }
        return RefreshIndicator(
          onRefresh: c.refreshData,
          child: CustomScrollView(
            controller: c.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _Stats(c: c),
                    const SizedBox(height: 12),
                    _LastLogin(c: c),
                    _Filters(c: c),
                    const SizedBox(height: 12),
                  ]),
                ),
              ),
              _Logs(c: c),
            ],
          ),
        );
      }),
    );
  }
}

class _Stats extends StatelessWidget {
  final SellerActivityLogController c;
  const _Stats({required this.c});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = c.stats.value;
      if (s == null) return const SizedBox.shrink();
      Widget row(Widget a, Widget b) => IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]),
          );
      return Column(children: [
        row(SellerStatCard(label: 'Events (90 days)', valueText: '${s.totalEvents}'),
            SellerStatCard(label: 'Actions today', valueText: '${s.staffActionsToday}')),
        const SizedBox(height: 10),
        row(SellerStatCard(label: 'Active staff today', valueText: '${s.activeStaffToday}'),
            SellerStatCard(label: 'Security alerts', valueText: '${s.securityAlerts}')),
      ]);
    });
  }
}

class _LastLogin extends StatelessWidget {
  final SellerActivityLogController c;
  const _LastLogin({required this.c});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      final login = c.stats.value?.lastLogin;
      if (login == null || login.at == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: LuxeSurface(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(Icons.login_rounded, color: cs.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Last login · ${login.actorName ?? 'Unknown'}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: cs.onSurface)),
                Text('${DateFormat('MMM d, h:mm a').format(login.at!.toLocal())}${login.ip != null ? ' · ${login.ip}' : ''}',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
              ]),
            ),
          ]),
        ),
      );
    });
  }
}

class _Filters extends StatelessWidget {
  final SellerActivityLogController c;
  const _Filters({required this.c});

  Future<void> _pickRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: c.from.value != null && c.to.value != null ? DateTimeRange(start: c.from.value!, end: c.to.value!) : null,
    );
    if (picked != null) c.setDateRange(picked.start, picked.end);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: TextField(
            key: const Key('activity_search'),
            controller: c.searchController,
            onChanged: c.onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search activity',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Obx(() => c.searchQuery.value.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        c.searchController.clear();
                        c.onSearchChanged('');
                      },
                    )),
              filled: true,
              fillColor: cs.surfaceContainerHighest,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Obx(() => IconButton.filledTonal(
              key: const Key('date_range'),
              tooltip: 'Filter by date',
              constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
              onPressed: () => _pickRange(context),
              isSelected: c.from.value != null,
              icon: const Icon(Icons.calendar_month_outlined),
            )),
      ]),
      Obx(() {
        if (c.from.value == null || c.to.value == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              label: Text('${DateFormat('MMM d').format(c.from.value!)} – ${DateFormat('MMM d, y').format(c.to.value!)}'),
              onDeleted: () => c.setDateRange(null, null),
            ),
          ),
        );
      }),
      const SizedBox(height: 10),
      Obx(() => LuxeFilterBar<String?>(
            title: 'Filter activity',
            values: const [null, ...kActivityLogCategories],
            selected: c.selectedCategory.value,
            labelOf: (v) => v == null ? 'All' : activityLogCategoryLabel(v),
            onSelected: c.setCategory,
            padding: EdgeInsets.zero,
          )),
    ]);
  }
}

class _Logs extends StatelessWidget {
  final SellerActivityLogController c;
  const _Logs({required this.c});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (c.isLoading.value) {
        return const SliverToBoxAdapter(child: SizedBox(height: 360, child: ListSkeleton(rows: 4, rowHeight: 84)));
      }
      if (c.loadFailed.value) {
        return SliverToBoxAdapter(
          child: SizedBox(height: 320, child: ErrorRetry(message: 'Could not load the activity log.', onRetry: c.loadLogs)),
        );
      }
      if (c.logs.isEmpty) {
        return SliverToBoxAdapter(
          child: EmptyMessage(
            icon: Icons.history_toggle_off_rounded,
            title: c.hasActiveFilters ? 'No activity matches these filters' : 'No activity recorded yet',
          ),
        );
      }
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        sliver: SliverList.builder(
          itemCount: c.logs.length + (c.hasMore ? 1 : 0),
          itemBuilder: (_, i) {
            if (i >= c.logs.length) {
              return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            }
            return ActivityLogTile(log: c.logs[i]);
          },
        ),
      );
    });
  }
}
