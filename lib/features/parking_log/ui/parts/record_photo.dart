import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../../application/state/parking_photo_provider.dart';
import '../labels.dart';

/// 반납할 때 낸 사진. 누르면 잘리지 않은 전체를 크게 본다.
class RecordPhoto extends ConsumerWidget {
  const RecordPhoto(this.returnId, {super.key});
  final String returnId;

  /// 세로로 찍은 사진에서도 기기가 잘리지 않게 정사각형으로 보인다.
  static const _shape = 1.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(parkingPhotoProvider(returnId));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.s20,
        Space.s16,
        Space.s20,
        Space.s4,
      ),
      child: switch (photo) {
        AsyncData(value: final jpeg?) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.s8,
          children: [
            // 새로 베끼면 다시 그릴 때마다 사진을 또 풀어 깜빡인다.
            _Photo(jpeg is Uint8List ? jpeg : Uint8List.fromList(jpeg)),
            _Note(AppLocalizations.of(context).parkingPhotoKept),
          ],
        ),
        // 읽는 동안 자리를 잡아 두어 아래 글이 밀리지 않는다.
        AsyncLoading() => const AspectRatio(aspectRatio: _shape),
        _ => _Note(AppLocalizations.of(context).parkingNoPhoto),
      },
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.jpeg);
  final Uint8List jpeg;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      image: true,
      label: l10n.parkingPhotoOpen,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Corner.lg),
        child: AspectRatio(
          aspectRatio: RecordPhoto._shape,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(
                jpeg,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => _Note(l10n.parkingNoPhoto),
              ),
              const Align(alignment: Alignment.bottomRight, child: _Enlarge()),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => unawaited(
                    showDialog<void>(
                      context: context,
                      builder: (_) => _WholePhoto(jpeg),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 누르면 커진다는 표시. 사진의 밝기와 상관없이 보이도록 바탕을 깐다.
class _Enlarge extends StatelessWidget {
  const _Enlarge();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.all(Space.s12),
      padding: const EdgeInsets.all(Space.s8),
      decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
      child: Icon(
        Icons.zoom_out_map,
        size: Extent.iconSm,
        color: colors.onSurface,
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.s4),
    child: WordText(
      text,
      style: DesignText.bodySm.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// 두 손가락으로 키워 본다.
class _WholePhoto extends StatelessWidget {
  const _WholePhoto(this.jpeg);
  final Uint8List jpeg;

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CloseButton(style: growingButton(context)),
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: Image.memory(
                  jpeg,
                  fit: BoxFit.contain,
                  semanticLabel: AppLocalizations.of(context).parkingPhoto,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
