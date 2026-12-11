import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/models/ai_studio/ai_generation_model.dart';
import 'package:book_store_app/app/modules/ai_studio/ai_format.dart';
import 'package:book_store_app/app/modules/ai_studio/ai_tool_meta.dart';
import 'package:book_store_app/app/modules/ai_studio/controllers/ai_studio_history_controller.dart';
import 'package:book_store_app/app/modules/ai_studio/widgets/ai_luxe_widgets.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AiStudioHistoryView extends GetView<AiStudioHistoryController> {
  const AiStudioHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'History'),
      body: Column(
        children: [
          Obx(() {
            final type = controller.filterToolType.value;
            return LuxeFilterBar<AiToolMeta?>(
              title: 'Filter history',
              values: controller.filterOptions,
              selected: type == null ? null : AiToolMeta.byToolType(type),
              labelOf: (m) => m?.shortTitle ?? 'All',
              keyOf: (m) => Key('aiFilter_${m?.toolType ?? 'all'}'),
              onSelected: (m) => controller.setFilter(m?.toolType),
            );
          }),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) return const ListSkeleton(rows: 6, rowHeight: 76);
              if (controller.items.isEmpty) {
                if (controller.loadFailed.value) {
                  return ErrorRetry(message: 'Could not load your history.', onRetry: controller.refresh);
                }
                final type = controller.filterToolType.value;
                return EmptyMessage(
                  icon: Icons.history_rounded,
                  title: 'No generations yet',
                  body: type == null ? 'Anything you generate in AI Studio shows up here.' : 'Nothing here for ${AiToolMeta.byToolType(type).shortTitle} yet.',
                );
              }
              return ListView.separated(
                controller: controller.scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                itemCount: controller.items.length + (controller.hasMore ? 1 : 0),
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  if (index >= controller.items.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
                    );
                  }
                  final generation = controller.items[index];
                  return AiGenerationRow(generation: generation, onTap: () => controller.openDetail(generation));
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// One generation in the history list.
class AiGenerationRow extends StatelessWidget {
  final AiGenerationModel generation;
  final VoidCallback onTap;

  const AiGenerationRow({super.key, required this.generation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final meta = AiToolMeta.byToolType(generation.toolType);
    final subject = AiFormat.subject(generation);
    final when = AiFormat.when(generation.createdAt);
    final cost = generation.isSucceeded && generation.creditsCharged > 0
        ? AiFormat.credits(generation.creditsCharged)
        : generation.isFailed
            ? 'Not charged'
            : null;
    final detail = [meta.shortTitle, if (when.isNotEmpty) when, if (cost != null) cost].join(' · ');
    return Semantics(
      button: true,
      label: '${subject ?? meta.title}, ${AiFormat.statusLabel(generation.status)}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: LuxeSurface(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AiToolIcon(meta.icon, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subject ?? meta.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: cs.onSurface)),
                    const SizedBox(height: 2),
                    Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AiStatusBadge(generation.status),
            ],
          ),
        ),
      ),
    );
  }
}
