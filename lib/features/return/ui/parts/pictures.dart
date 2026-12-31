import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

/// 반납만 쓰는 꾸밈 그림. 크기와 형식의 약속은 docs/design/pictures.md에 있다.
/// 화면 읽기는 건너뛰고, 그림이 없어도 자리만 비우고 화면은 그대로 쓴다.
const _images = 'assets/return/images';

/// 세운 모습의 문제. 자전거는 그대로 두고 막힌 것만 다르다.
enum IssueScene {
  tactile('issue_tactile.svg'),
  crosswalk('issue_crosswalk.svg'),
  road('issue_road.svg'),
  fallen('issue_fallen.svg'),
  missing('issue_missing.svg');

  const IssueScene(this.file);
  final String file;
}

/// 색이 정해져 있어 노란 안내 창 위에서만 쓴다.
class IssuePicture extends StatelessWidget {
  const IssuePicture(this.scene, {super.key});
  final IssueScene scene;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 176,
    height: 121,
    child: createCompatVectorGraphic(
      loader: AssetBytesLoader('assets/return/icons/${scene.file}'),
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox(),
    ),
  );
}

class PiggyBank extends StatelessWidget {
  const PiggyBank({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Bitmap('$_images/piggy.png', size: Size.square(38));
}

/// AI의 답만으로 끝내지 못해 한 번 더 볼 때.
class ReviewBike extends StatelessWidget {
  const ReviewBike({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Bitmap('$_images/bike_review.webp', size: Size(116, 88));
}

class _Bitmap extends StatelessWidget {
  const _Bitmap(this.path, {required this.size});

  final String path;
  final Size size;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: Image.asset(
      path,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox(),
    ),
  );
}
