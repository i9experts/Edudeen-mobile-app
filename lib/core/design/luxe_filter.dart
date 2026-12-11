import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The app's list filter: a "Showing …" line with a button that opens a bottom
/// sheet of option tiles. A pick only takes effect on Apply.
///
/// Labels are passed in ready to show. Set [translate] on buyer screens so the
/// widget's own words follow the app language (seller screens are English).
class LuxeFilterBar<T> extends StatelessWidget {
  const LuxeFilterBar({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    required this.title,
    this.countOf,
    this.keyOf,
    this.iconOf,
    this.noun,
    this.buttonLabel = 'Filter',
    this.buttonIcon = Icons.tune_rounded,
    this.translate = false,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  /// Heading of the sheet, e.g. "Filter orders".
  final String title;

  /// Server counts; a null count shows the bare label.
  final int? Function(T)? countOf;
  final Key? Function(T)? keyOf;
  final IconData Function(T)? iconOf;

  /// Plural of what is listed ("orders"): the apply button then reads
  /// "Show 6 orders" when the count is known.
  final String? noun;
  final String buttonLabel;
  final IconData buttonIcon;
  final bool translate;
  final EdgeInsetsGeometry padding;

  String _t(String s) => translate ? s.tr : s;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Luxe.onGold : Colors.white;
    final count = countOf?.call(selected);
    final current = count == null ? labelOf(selected) : '${labelOf(selected)} · $count';
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_t('Showing'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                Text(
                  current,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: Luxe.serif, fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: _t(buttonLabel),
            child: GestureDetector(
              key: const Key('filterButton'),
              onTap: () => _open(context),
              behavior: HitTestBehavior.opaque,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  gradient: dark ? Luxe.goldGradient : Luxe.inkGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(buttonIcon, size: 18, color: fg),
                    const SizedBox(width: 8),
                    ExcludeSemantics(
                      child: Text(_t(buttonLabel), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet<T>(bar: this),
    );
  }
}

class _FilterSheet<T> extends StatefulWidget {
  const _FilterSheet({required this.bar});
  final LuxeFilterBar<T> bar;

  @override
  State<_FilterSheet<T>> createState() => _FilterSheetState<T>();
}

class _FilterSheetState<T> extends State<_FilterSheet<T>> {
  late T _draft = widget.bar.selected;

  LuxeFilterBar<T> get bar => widget.bar;

  void _apply() {
    Navigator.of(context).pop();
    if (_draft != bar.selected) bar.onSelected(_draft);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final count = bar.countOf?.call(_draft);
    final applyLabel = bar.noun != null && count != null
        ? 'Show $count ${count == 1 ? bar.noun!.substring(0, bar.noun!.length - 1) : bar.noun}'
        : bar._t('Apply');
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .85),
      decoration: BoxDecoration(color: cs.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(bar.title, style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  ),
                  IconButton.filledTonal(
                    tooltip: bar._t('Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < bar.values.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: _tile(bar.values[i])),
                                const SizedBox(width: 10),
                                Expanded(child: i + 1 < bar.values.length ? _tile(bar.values[i + 1]) : const SizedBox.shrink()),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  OutlinedButton(
                    key: const Key('filterReset'),
                    onPressed: () => setState(() => _draft = bar.values.first),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      foregroundColor: cs.onSurface,
                      side: BorderSide(color: cs.outlineVariant, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(bar._t('Reset')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      button: true,
                      child: GestureDetector(
                        key: const Key('filterApply'),
                        onTap: _apply,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(gradient: Luxe.goldGradient, borderRadius: BorderRadius.circular(16)),
                          child: Text(applyLabel, style: const TextStyle(color: Luxe.onGold, fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(T value) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = value == _draft;
    final count = bar.countOf?.call(value);
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: bar.keyOf?.call(value),
        onTap: () => setState(() => _draft = value),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            gradient: on ? Luxe.inkGradient : null,
            color: on ? null : cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? Luxe.gold : cs.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: on ? .18 : .12), borderRadius: BorderRadius.circular(11)),
                    child: Icon(
                      bar.iconOf?.call(value) ?? (on ? Icons.check_rounded : Icons.filter_list_rounded),
                      size: 18,
                      color: on || dark ? Luxe.goldLight : Luxe.goldDeep,
                    ),
                  ),
                  if (count != null)
                    Text('$count', style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: on ? Luxe.goldLight : cs.onSurface)),
                ],
              ),
              const SizedBox(height: 8),
              Text(bar.labelOf(value), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? Colors.white : cs.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}
