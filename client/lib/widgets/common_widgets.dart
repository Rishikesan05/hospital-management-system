import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

String formatLkr(double amount) {
  final fmt = NumberFormat('#,##0.00', 'en_US');
  return 'LKR ${fmt.format(amount)}';
}

String formatLkrCompact(double amount) {
  final fmt = NumberFormat('#,##0', 'en_US');
  return 'LKR ${fmt.format(amount)}';
}

class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: const [
          BoxShadow(color: Color(0x060F172A), blurRadius: 6, offset: Offset(0, 1)),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

class TableCol {
  final String label;
  final int flex;
  final Alignment alignment;

  const TableCol(this.label, {this.flex = 2, this.alignment = Alignment.centerLeft});
}

/// Full-width, hairline-bordered enterprise table matching Figma/Stitch pixel fidelity.
class AppDataTable extends StatelessWidget {
  final List<TableCol> columns;
  final List<List<Widget>> rows;
  final int? selectedIndex;
  final ValueChanged<int>? onRowTap;

  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.selectedIndex,
    this.onRowTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 10, top: 4),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
          ),
          child: Row(
            children: columns
                .map((c) => Expanded(
                      flex: c.flex,
                      child: Align(
                        alignment: c.alignment,
                        child: Text(
                          c.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ),
        ...List.generate(rows.length, (rowIdx) {
          final isSelected = selectedIndex == rowIdx;
          final cells = rows[rowIdx];
          return _HoverTableRow(
            isSelected: isSelected,
            isLast: rowIdx == rows.length - 1,
            onTap: onRowTap != null ? () => onRowTap!(rowIdx) : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(columns.length, (colIdx) {
                return Expanded(
                  flex: columns[colIdx].flex,
                  child: Padding(
                    padding: EdgeInsets.only(right: colIdx == columns.length - 1 ? 0 : 12),
                    child: Align(
                      alignment: columns[colIdx].alignment,
                      child: cells[colIdx],
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ],
    );
  }
}

class _HoverTableRow extends StatefulWidget {
  final bool isSelected;
  final bool isLast;
  final VoidCallback? onTap;
  final Widget child;

  const _HoverTableRow({
    required this.isSelected,
    required this.isLast,
    this.onTap,
    required this.child,
  });

  @override
  State<_HoverTableRow> createState() => _HoverTableRowState();
}

class _HoverTableRowState extends State<_HoverTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isSelected
        ? const Color(0xFFF0F9FF)
        : _hovered
            ? AppColors.surfaceMuted
            : Colors.transparent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: bg,
            border: widget.isLast
                ? null
                : const Border(bottom: BorderSide(color: AppColors.rowDivider, width: 1)),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const StatusPill({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
  });

  factory StatusPill.fromStatus(String status) {
    final s = status.toLowerCase();
    if (s.contains('completed') ||
        s.contains('paid') ||
        s.contains('dispensed') ||
        s.contains('on duty') ||
        s.contains('present') ||
        s.contains('approved') ||
        s.contains('in stock') ||
        s == 'opd') {
      return StatusPill(label: status, bg: AppColors.successBg, fg: AppColors.successText);
    }
    if (s.contains('icu') ||
        s.contains('expiring') ||
        s.contains('due') ||
        s.contains('absent') ||
        s.contains('declined') ||
        s.contains('cancelled')) {
      return StatusPill(label: status, bg: AppColors.dangerBg, fg: AppColors.dangerText);
    }
    if (s.contains('waiting') ||
        s.contains('pending') ||
        s.contains('low stock') ||
        s.contains('on leave') ||
        s.contains('partial')) {
      return StatusPill(label: status, bg: AppColors.warningBg, fg: AppColors.warningText);
    }
    if (s.contains('checked-in') ||
        s.contains('consultation') ||
        s.contains('analysis') ||
        s.contains('active rx') ||
        s.contains('ready') ||
        s.contains('ward')) {
      return StatusPill(label: status, bg: AppColors.infoBg, fg: AppColors.infoText);
    }
    return StatusPill(label: status, bg: AppColors.neutralBg, fg: AppColors.neutralText);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: fg),
      ),
    );
  }
}

class CountChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const CountChip({
    super.key,
    required this.label,
    this.bg = AppColors.neutralBg,
    this.fg = AppColors.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        softWrap: false,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: fg),
      ),
    );
  }
}

class AllergyBanner extends StatelessWidget {
  final String text;

  const AllergyBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.dangerBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.dangerText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.dangerText),
            ),
          ),
        ],
      ),
    );
  }
}

class KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color valueColor;
  final Color subtitleColor;

  const KpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    this.valueColor = AppColors.ink,
    this.subtitleColor = AppColors.textMuted,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: valueColor, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: subtitleColor)),
        ],
      ),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  final List<String> tabs;
  final int activeIndex;
  final ValueChanged<int> onChanged;

  const SegmentedTabs({
    super.key,
    required this.tabs,
    required this.activeIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(tabs.length, (i) {
          final active = i == activeIndex;
          return InkWell(
            onTap: () => onChanged(i),
            borderRadius: BorderRadius.circular(7),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                tabs[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class PaginationFooter extends StatelessWidget {
  final String summary;
  final int currentPage;
  final int totalPages;
  final ValueChanged<int>? onPageChanged;

  const PaginationFooter({
    super.key,
    required this.summary,
    this.currentPage = 1,
    this.totalPages = 1,
    this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final safeCurrent = currentPage.clamp(1, safeTotal);

    Widget pageBtn(String text, {bool active = false, bool enabled = true, VoidCallback? onTap}) {
      return InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: active ? AppColors.primary : AppColors.border),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active
                  ? Colors.white
                  : enabled
                      ? AppColors.textSecondary
                      : AppColors.border,
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rowDivider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(summary, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          Row(
            children: [
              pageBtn(
                '<',
                enabled: safeCurrent > 1 && onPageChanged != null,
                onTap: () => onPageChanged?.call(safeCurrent - 1),
              ),
              const SizedBox(width: 6),
              for (int p = 1; p <= safeTotal && p <= 5; p++) ...[
                pageBtn(
                  '$p',
                  active: p == safeCurrent,
                  enabled: onPageChanged != null && p != safeCurrent,
                  onTap: () => onPageChanged?.call(p),
                ),
                const SizedBox(width: 6),
              ],
              pageBtn(
                '>',
                enabled: safeCurrent < safeTotal && onPageChanged != null,
                onTap: () => onPageChanged?.call(safeCurrent + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x660F172A),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 8),
              Text(message, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textSecondary)),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    autofocus: true,
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(cancelLabel, style: const TextStyle(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: destructive
                        ? ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white)
                        : null,
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(confirmLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

void showToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        width: 420,
        duration: const Duration(seconds: 3),
        backgroundColor: error ? const Color(0xFF7F1D1D) : AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Row(
          children: [
            Icon(error ? Icons.error_outline : Icons.check_circle_outline, size: 18, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(fontSize: 13, color: Colors.white))),
          ],
        ),
      ),
    );
}

/// Labelled form field with inline error text under the input (ui-ux-pro-max: error placement).
class FormFieldBlock extends StatelessWidget {
  final String label;
  final Widget child;
  final String? error;
  final bool required;

  const FormFieldBlock({super.key, required this.label, required this.child, this.error, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: [if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.dangerText))],
            ),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          child,
          if (error != null) ...[
            const SizedBox(height: 5),
            Text(error!, style: const TextStyle(fontSize: 11.5, color: AppColors.dangerText)),
          ],
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({super.key, required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 28, color: AppColors.textMuted),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Two-pane module layout: side-by-side on desktop, stacked below 1180px (ui-ux-pro-max: LayoutBuilder responsive).
class SplitLayout extends StatelessWidget {
  final Widget main;
  final Widget side;

  const SplitLayout({super.key, required this.main, required this.side});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1000) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [main, const SizedBox(height: 16), side],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 8, child: main),
            const SizedBox(width: 20),
            Expanded(flex: 4, child: side),
          ],
        );
      },
    );
  }
}

Future<void> showSlideOverDrawer({
  required BuildContext context,
  required String title,
  required Widget body,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close $title',
    barrierColor: const Color(0x660F172A),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (ctx, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.white,
          elevation: 8,
          child: SizedBox(
            width: 440,
            height: double.infinity,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Close', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: body,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
