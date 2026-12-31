import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

/// 경고 세모. `Icon`처럼 크기와 색을 둘레의 [IconTheme]에서 받는다.
/// 화면 읽기는 건너뛰고, 파일이 없어도 자리만 비운다.
class WarningSign extends StatelessWidget {
  const WarningSign({super.key});

  @override
  Widget build(BuildContext context) {
    final IconThemeData(:size, :color) = IconTheme.of(context);
    return SizedBox.square(
      dimension: size,
      child: createCompatVectorGraphic(
        loader: const AssetBytesLoader('assets/design/icons/warning.svg'),
        colorFilter: color == null
            ? null
            : ColorFilter.mode(color, BlendMode.srcIn),
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox(),
      ),
    );
  }
}
