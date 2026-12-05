import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NexoMarkdownView extends StatelessWidget {
  final String data;
  final TextStyle? baseStyle;

  const NexoMarkdownView({super.key, required this.data, this.baseStyle});

  @override
  Widget build(BuildContext context) {
    final defaultStyle = baseStyle ??
        TextStyle(
          fontSize: 14.5,
          height: 1.5,
          color: Theme.of(context).textTheme.bodyLarge?.color,
        );

    final lines = data.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) => _buildLine(context, line, defaultStyle)).toList(),
    );
  }

  Widget _buildLine(BuildContext context, String line, TextStyle base) {
    final trimmed = line.trimLeft();
    if (trimmed.isEmpty) return const SizedBox(height: 6);

    if (trimmed.startsWith('### ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Text.rich(_parseInline(trimmed.substring(4), base.copyWith(fontSize: 16, fontWeight: FontWeight.w700))),
      );
    }
    if (trimmed.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 3),
        child: Text.rich(_parseInline(trimmed.substring(3), base.copyWith(fontSize: 18, fontWeight: FontWeight.w800))),
      );
    }
    if (trimmed.startsWith('# ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text.rich(_parseInline(trimmed.substring(2), base.copyWith(fontSize: 20, fontWeight: FontWeight.w800))),
      );
    }
    if (trimmed.startsWith('- [x] ') || trimmed.startsWith('- [X] ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_box_rounded, size: 17, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                _parseInline(trimmed.substring(6), base.copyWith(decoration: TextDecoration.lineThrough)),
              ),
            ),
          ],
        ),
      );
    }
    if (trimmed.startsWith('- [ ] ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_box_outline_blank_rounded, size: 17, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text.rich(_parseInline(trimmed.substring(6), base))),
          ],
        ),
      );
    }
    if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4, left: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('•  ', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
            Expanded(child: Text.rich(_parseInline(trimmed.substring(2), base))),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(_parseInline(line, base)),
    );
  }

  TextSpan _parseInline(String text, TextStyle base) {
    final pattern = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|~~[^~]+~~|`[^`]+`)');
    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start), style: base));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: base.copyWith(fontWeight: FontWeight.w800),
        ));
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: base.copyWith(fontStyle: FontStyle.italic),
        ));
      } else if (token.startsWith('~~') && token.endsWith('~~')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: base.copyWith(decoration: TextDecoration.lineThrough),
        ));
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: base.copyWith(
            fontFamily: 'Consolas',
            backgroundColor: AppColors.surfaceSoft,
            color: AppColors.primaryDark,
          ),
        ));
      }
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd), style: base));
    }
    return TextSpan(children: spans, style: base);
  }
}

class NexoMarkdownEditor extends StatefulWidget {
  final TextEditingController controller;
  final String label;

  const NexoMarkdownEditor({
    super.key,
    required this.controller,
    this.label = 'Descrição (Markdown ao vivo)',
  });

  @override
  State<NexoMarkdownEditor> createState() => _NexoMarkdownEditorState();
}

class _NexoMarkdownEditorState extends State<NexoMarkdownEditor> {
  void _wrapSelection(String prefix, [String suffix = '']) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final start = sel.start >= 0 ? sel.start : text.length;
    final end = sel.end >= 0 ? sel.end : text.length;
    final selected = text.substring(start, end);
    final replacement = '$prefix${selected.isEmpty ? 'texto' : selected}$suffix';
    final nextText = text.replaceRange(start, end, replacement);
    widget.controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: start + prefix.length + (selected.isEmpty ? 5 : selected.length),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(widget.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const Spacer(),
            _ToolBtn(label: 'B', bold: true, onTap: () => _wrapSelection('**', '**')),
            _ToolBtn(label: 'I', italic: true, onTap: () => _wrapSelection('*', '*')),
            _ToolBtn(label: 'S', strike: true, onTap: () => _wrapSelection('~~', '~~')),
            _ToolBtn(label: '<>', onTap: () => _wrapSelection('`', '`')),
            _ToolBtn(label: '•', onTap: () => _wrapSelection('\n- ', '')),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          maxLines: 4,
          minLines: 3,
          decoration: const InputDecoration(
            hintText: 'Use **negrito**, *itálico*, `código`, - listas...',
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) {
            if (value.text.trim().isEmpty) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Prévia em tempo real',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                  const SizedBox(height: 6),
                  NexoMarkdownView(data: value.text),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ToolBtn extends StatelessWidget {
  final String label;
  final bool bold;
  final bool italic;
  final bool strike;
  final VoidCallback onTap;

  const _ToolBtn({
    required this.label,
    this.bold = false,
    this.italic = false,
    this.strike = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 28,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.primaryDark,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              decoration: strike ? TextDecoration.lineThrough : TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
