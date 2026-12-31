import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/layouts/outcome_layout.dart';
import 'package:return_assistant/design/layouts/waiting_layout.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../application/state/bike_provider.dart';
import '../domain/value_object/bike_number.dart';
import 'bike_card.dart';

/// QR로 연 자전거가 맞는지 보여 준다. 대여는 이용자가 눌러야 시작한다.
class BikeCheckView extends StatelessWidget {
  const BikeCheckView({
    required this.number,
    required this.onRide,
    required this.onClose,
    super.key,
  });

  /// 링크에 적힌 번호가 자전거 번호의 모양이 아니면 null이다.
  final BikeNumber? number;
  final VoidCallback onRide;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: CloseButton(style: growingButton(context), onPressed: onClose),
        ),
        Expanded(
          child: switch (number) {
            final number? => _Answer(number, onRide: onRide, onClose: onClose),
            null => _Unavailable(onClose: onClose),
          },
        ),
      ],
    ),
  );
}

class _Answer extends ConsumerWidget {
  const _Answer(this.number, {required this.onRide, required this.onClose});
  final BikeNumber number;
  final VoidCallback onRide;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final found = ref.watch(bikeProvider(number));
    if (found.isLoading) {
      return WaitingLayout(
        title: l10n.bikeChecking,
        picture: const CircularProgressIndicator(),
      );
    }
    return switch (found.value) {
      Ok(value: final bike?) => BikeCard(bike, onRide: onRide),
      Ok() => _Unavailable(onClose: onClose),
      Failed() || null => OutcomeLayout(
        picture: const Icon(Icons.cloud_off),
        title: l10n.bikeNotCheckedTitle,
        body: l10n.bikeNotCheckedBody,
        actions: [
          QuietButton(l10n.bikeLater, onPressed: onClose),
          MainButton(
            l10n.bikeCheckAgain,
            onPressed: () => ref.invalidate(bikeProvider(number)),
          ),
        ],
      ),
    };
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutcomeLayout(
      picture: const Icon(Icons.block),
      title: l10n.bikeUnavailableTitle,
      body: l10n.bikeUnavailableBody,
      actions: [MainButton(l10n.doneButton, onPressed: onClose)],
    );
  }
}
