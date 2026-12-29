import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 꾸밈 그림. 크기와 형식의 약속은 docs/design/pictures.md에 있다.
/// 화면 읽기는 건너뛰고, 그림이 없어도 자리만 비우고 화면은 그대로 쓴다.
const _images = 'assets/images';

/// `Icon`처럼 크기와 색을 둘레의 [IconTheme]에서 받는다.
class WarningSign extends StatelessWidget {
  const WarningSign({super.key});

  @override
  Widget build(BuildContext context) {
    final IconThemeData(:size, :color) = IconTheme.of(context);
    return SizedBox.square(
      dimension: size,
      child: SvgPicture.asset(
        'assets/icons/warning.svg',
        colorFilter: color == null
            ? null
            : ColorFilter.mode(color, BlendMode.srcIn),
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox(),
      ),
    );
  }
}

class PiggyBank extends StatelessWidget {
  const PiggyBank({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Bitmap('$_images/piggy.png', size: Size.square(38));
}

class ReturnedBike extends StatelessWidget {
  const ReturnedBike({
    required this.needsReview,
    this.faint = false,
    super.key,
  });

  final bool needsReview;

  /// 글자와 겹칠 수 있을 때 글자가 먼저 읽히게 한다.
  final bool faint;

  @override
  Widget build(BuildContext context) => _Bitmap(
    needsReview ? '$_images/bike_review.webp' : '$_images/bike_checked.webp',
    size: const Size(116, 88),
    opacity: faint ? 0.25 : 1,
  );
}

class _Bitmap extends StatelessWidget {
  const _Bitmap(this.path, {required this.size, this.opacity = 1});

  final String path;
  final Size size;
  final double opacity;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: Image.asset(
      path,
      opacity: AlwaysStoppedAnimation(opacity),
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox(),
    ),
  );
}
