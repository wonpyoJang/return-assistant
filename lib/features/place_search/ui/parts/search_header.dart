import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

/// 아이폰은 오른쪽의 「취소」로, 안드로이드는 왼쪽의 뒤로 가기로 닫는다.
class SearchHeader extends StatelessWidget {
  const SearchHeader({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.onClose,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final apple = switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2,
      child: Padding(
        padding: apple
            ? const EdgeInsets.fromLTRB(Space.s20, Space.s4, Space.s8, Space.s4)
            : const EdgeInsets.fromLTRB(Space.s4, 8, Space.s16, 8),
        child: Row(
          spacing: Space.s4,
          children: [
            if (!apple)
              BackButton(style: growingButton(context), onPressed: onClose),
            Expanded(
              child: _Field(
                controller: controller,
                onChanged: onChanged,
                onClear: onClear,
              ),
            ),
            if (apple) QuietButton(l10n.placeCancel, onPressed: onClose),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        style: texts.bodyLarge,
        decoration: InputDecoration(
          hintText: isLargeText(context) ? l10n.placeHintShort : l10n.placeHint,
          hintStyle: texts.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
          filled: true,
          fillColor: colors.surfaceContainerLow,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: Space.s12),
          constraints: const BoxConstraints(minHeight: Extent.touch),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Corner.md),
            borderSide: BorderSide.none,
          ),
          prefixIcon: Icon(Icons.search, size: growingIcon(context, 20)),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.placeWordClear,
                  onPressed: onClear,
                  icon: Icon(
                    Icons.close,
                    size: growingIcon(context, Extent.iconSm),
                  ),
                ),
        ),
      ),
    );
  }
}
