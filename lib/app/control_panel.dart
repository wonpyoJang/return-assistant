import 'package:flutter/material.dart';

import '../features/return/domain/service/return_policy.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import '../features/return/ui/labels.dart';

/// 실제 앱에는 없는, 상황을 바꿔 보기 위한 조작판.
class ControlPanel extends StatelessWidget {
  const ControlPanel({
    required this.judge,
    required this.server,
    required this.stage,
    required this.appOpen,
    required this.onStage,
    required this.onLocale,
    required this.onBrightness,
    required this.onChanged,
    required this.onToggleApp,
    required this.onNewRide,
    required this.onScan,
    super.key,
  });

  final FakeJudge judge;
  final FakeServer server;
  final RolloutStage stage;
  final bool appOpen;
  final ValueChanged<RolloutStage> onStage;
  final ValueChanged<Locale> onLocale;
  final ValueChanged<Brightness> onBrightness;
  final VoidCallback onChanged;
  final VoidCallback onToggleApp;
  final VoidCallback onNewRide;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.demoPanelTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(l10n.demoPanelBody),
        Text(l10n.notOfficialApp),
        LanguageChoices(onSelected: onLocale),
        Choices(
          title: l10n.demoBrightness,
          values: const [Brightness.light, Brightness.dark],
          selected: Theme.of(context).brightness,
          label: (v) => switch (v) {
            Brightness.light => l10n.demoBrightnessLight,
            Brightness.dark => l10n.demoBrightnessDark,
          },
          onSelected: onBrightness,
        ),
        Choices(
          title: l10n.demoScene,
          values: Scene.values,
          selected: judge.scene,
          label: (v) => switch (v) {
            Scene.good => l10n.demoSceneGood,
            Scene.tactile => l10n.demoSceneTactile,
            Scene.missing => l10n.demoSceneMissing,
            Scene.dark => l10n.demoSceneDark,
          },
          onSelected: (v) {
            judge.scene = v;
            onChanged();
          },
        ),
        Choices(
          title: l10n.demoAiSpeed,
          values: const [false, true],
          selected: judge.slow,
          label: (slow) => slow ? l10n.demoAiSlow : l10n.demoAiFast,
          onSelected: (v) {
            judge.slow = v;
            onChanged();
          },
        ),
        Choices(
          title: l10n.demoNetwork,
          values: Network.values,
          selected: server.network,
          label: (v) => switch (v) {
            Network.normal => l10n.demoNetworkNormal,
            Network.offline => l10n.demoNetworkOffline,
            Network.replyLost => l10n.demoNetworkReplyLost,
            Network.refusing => l10n.demoNetworkRefusing,
          },
          onSelected: (v) {
            server.network = v;
            onChanged();
          },
        ),
        Choices(
          title: l10n.demoStage,
          values: RolloutStage.values,
          selected: stage,
          label: (v) => switch (v) {
            RolloutStage.shadow => l10n.stageShadow,
            RolloutStage.advise => l10n.stageAdvise,
            RolloutStage.enforce => l10n.stageEnforce,
          },
          onSelected: onStage,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onToggleApp,
                child: Text(appOpen ? l10n.demoCloseApp : l10n.demoOpenApp),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: onNewRide,
                child: Text(l10n.rideAgainButton),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(onPressed: onScan, child: Text(l10n.demoScan)),
        ),
      ],
    );
  }
}

class LanguageChoices extends StatelessWidget {
  const LanguageChoices({required this.onSelected, super.key});
  final ValueChanged<Locale> onSelected;

  @override
  Widget build(BuildContext context) => Choices(
    title: AppLocalizations.of(context).demoLanguage,
    values: AppLocalizations.supportedLocales,
    selected: Localizations.localeOf(context),
    // 언어 이름은 그 언어를 쓰는 사람이 알아보게 번역하지 않는다.
    label: (v) => v.languageCode == 'ko' ? '한국어' : 'English',
    onSelected: onSelected,
  );
}

class Choices<T> extends StatelessWidget {
  const Choices({
    required this.title,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    super.key,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(label(value), overflow: TextOverflow.visible),
                  selected: value == selected,
                  onSelected: (_) => onSelected(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
