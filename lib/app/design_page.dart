import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../design/tokens/shape.dart';
import '../design/tokens/type.dart';
import '../l10n/generated/app_localizations.dart';
import 'control_panel.dart';
import 'design_samples.dart';

/// 디자인 부품을 밝은 화면과 어두운 화면에 나란히 세워 둔다.
class DesignPage extends StatefulWidget {
  const DesignPage({super.key});

  @override
  State<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends State<DesignPage> {
  Locale? _locale;
  double _textScale = 1;

  @override
  Widget build(BuildContext context) => Localizations.override(
    context: context,
    locale: _locale,
    child: Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.s24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.designTitle, style: DesignText.titleXl),
                      Text(l10n.designBody, style: DesignText.bodySm),
                      LanguageChoices(
                        onSelected: (v) => setState(() => _locale = v),
                      ),
                      Choices(
                        title: l10n.designTextSize,
                        values: const [1.0, 1.5, 2.0],
                        selected: _textScale,
                        label: (scale) => '${(scale * 100).round()}%',
                        onSelected: (v) => setState(() => _textScale = v),
                      ),
                      for (final (:title, :samples) in designGroups(l10n)) ...[
                        const SizedBox(height: Space.s32),
                        Semantics(
                          header: true,
                          child: Text(title, style: DesignText.titleLg),
                        ),
                        for (final sample in samples)
                          _SampleRow(sample, textScale: _textScale),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _SampleRow extends StatelessWidget {
  const _SampleRow(this.sample, {required this.textScale});
  final DesignSample sample;
  final double textScale;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.s8,
      children: [
        Text(sample.name, style: DesignText.label),
        LayoutBuilder(
          builder: (context, box) => Flex(
            direction: box.maxWidth >= 600 ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.s16,
            children: [
              for (final brightness in Brightness.values.reversed)
                if (box.maxWidth >= 600)
                  Expanded(child: _Stand(sample, brightness, textScale))
                else
                  _Stand(sample, brightness, textScale),
            ],
          ),
        ),
      ],
    ),
  );
}

/// 부품 하나가 놓이는 자리. 너비는 휴대폰과 비슷하다.
class _Stand extends StatelessWidget {
  const _Stand(this.sample, this.brightness, this.textScale);
  final DesignSample sample;
  final Brightness brightness;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final theme = appTheme(brightness);
    final fills = sample.height != null;
    return Theme(
      data: theme,
      child: MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Material(
          color: sample.ground ?? theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(Corner.lg),
          clipBehavior: Clip.antiAlias,
          child: Container(
            height: sample.height,
            width: double.infinity,
            padding: fills ? null : const EdgeInsets.all(Space.s20),
            child: fills ? sample.part : Center(child: sample.part),
          ),
        ),
      ),
    );
  }
}
