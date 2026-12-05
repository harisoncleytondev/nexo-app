import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Wraps any item so pressing and holding (~2s) on Android touch or Windows mouse
/// (or right-clicking on Windows) opens a clean Edit / Delete menu.
class HoldActionMenu extends StatefulWidget {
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

  @override
  State<HoldActionMenu> createState() => _HoldActionMenuState();
}

class _HoldActionMenuState extends State<HoldActionMenu> {
  Timer? _holdTimer;
  bool _holding = false;

  void _startHold() {
    _holdTimer?.cancel();
    setState(() => _holding = true);
    _holdTimer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() => _holding = false);
      _openMenu();
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    if (_holding && mounted) {
      setState(() => _holding = false);
    }
  }

  void _openMenu() {
    if (widget.onEdit == null && widget.onDelete == null) return;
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
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (widget.onEdit != null)
                    ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
                      title: const Text('Editar', style: TextStyle(fontWeight: FontWeight.w600)),
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onEdit!();
                      },
                    ),
                  if (widget.onDelete != null)
                    ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      leading: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
                      title: const Text(
                        'Excluir',
                        style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.expense),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onDelete!();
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
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _cancelHold(),
      onTapCancel: _cancelHold,
      onSecondaryTapUp: (_) => _openMenu(),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: _holding ? 0.65 : 1.0,
        child: widget.child,
      ),
    );
  }
}
