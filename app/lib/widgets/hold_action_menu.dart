import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Wraps any item so long-pressing on Android touch or Windows mouse
/// (or right-clicking on Windows) opens a clean Edit / Delete menu.
class HoldActionMenu extends StatelessWidget {
  final Widget child;
  final String title;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const HoldActionMenu({
    super.key,
    required this.child,
    required this.title,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  void _openMenu(BuildContext context) {
    if (onEdit == null && onDelete == null) return;
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (onEdit != null)
                    ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
                      title: const Text('Editar', style: TextStyle(fontWeight: FontWeight.w600)),
                      onTap: () {
                        Navigator.pop(ctx);
                        onEdit!();
                      },
                    ),
                  if (onDelete != null)
                    ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      leading: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
                      title: const Text(
                        'Excluir',
                        style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.expense),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        onDelete!();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: () => _openMenu(context),
      onSecondaryTapUp: (_) => _openMenu(context),
      child: child,
    );
  }
}
