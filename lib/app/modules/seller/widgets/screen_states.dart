import 'package:book_store_app/app/components/skeleton.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';

// Shared loading / error / empty states for seller screens (English only).
// Luxe styling; the keys (`listSkeleton`, `retry`) are used by tests.

/// Placeholder rows while the first page loads.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.rows = 5, this.rowHeight = 72});
  final int rows;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: const Key('listSkeleton'),
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rows,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Skeleton(height: rowHeight, width: double.infinity, cornerRadius: 22),
    );
  }
}

/// Error message with a Retry button.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        // The bottom padding Scaffold(extendBody) reports (the floating dock +
        // system inset) keeps the message centred above the dock, not behind it.
        padding: EdgeInsets.fromLTRB(28, 28, 28, 28 + MediaQuery.paddingOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: cs.error.withValues(alpha: .1), borderRadius: BorderRadius.circular(24)),
            child: Icon(Icons.cloud_off_rounded, size: 32, color: cs.error),
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurface)),
          const SizedBox(height: 16),
          LuxeButton(key: const Key('retry'), label: 'Retry', icon: Icons.refresh_rounded, style: LuxeButtonStyle.ghost, expand: false, height: 46, onPressed: onRetry),
        ]),
      ),
    );
  }
}

/// Empty list message (icon, title, optional body).
class EmptyMessage extends StatelessWidget {
  const EmptyMessage({super.key, required this.icon, required this.title, this.body});
  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        // The bottom padding Scaffold(extendBody) reports (the floating dock +
        // system inset) keeps the message centred above the dock, not behind it.
        padding: EdgeInsets.fromLTRB(28, 28, 28, 28 + MediaQuery.paddingOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(26)),
            child: Icon(icon, size: 34, color: Luxe.goldDeep),
          ),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface)),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurfaceVariant)),
          ],
        ]),
      ),
    );
  }
}
