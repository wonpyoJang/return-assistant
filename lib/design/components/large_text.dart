import 'package:flutter/material.dart';

/// 1.5배를 넘으면 옆에 두던 것을 위아래로 놓는다.
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 15;

/// 이미 큰 제목은 덜 키우되, 끝까지 키운 본문보다는 크게 둔다.
TextScaler titleScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2.4);

/// 글 옆의 아이콘을 글자와 함께 키운다. 글이 밀리지 않게 두 배에서 멈춘다.
double growingIcon(BuildContext context, [double size = 24]) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2).scale(size);

/// 뒤로와 닫기처럼 그림만 있는 버튼의 그림을 키운다.
ButtonStyle growingButton(BuildContext context, [double size = 24]) =>
    IconButton.styleFrom(iconSize: growingIcon(context, size));

/// 큰 글자에서는 글이 화면 끝에서 딱 끝나 보일 수 있어, 아래에 더 있다는
/// 막대를 늘 보인다. 휴대폰의 기본 막대는 흐리고 가늘어 저시력인 사람이 못 본다.
class LargeTextBar extends StatefulWidget {
  const LargeTextBar({required this.builder, this.color, super.key});
  final Widget Function(ScrollController controller) builder;

  /// 화면의 밝기와 다른 바탕 위에서만 준다.
  final Color? color;

  @override
  State<LargeTextBar> createState() => _LargeTextBarState();
}

class _LargeTextBarState extends State<LargeTextBar> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.builder(_controller);
    if (!isLargeText(context)) return content;
    return RawScrollbar(
      controller: _controller,
      thumbVisibility: true,
      thickness: 6,
      radius: const Radius.circular(3),
      thumbColor: widget.color ?? Theme.of(context).colorScheme.primary,
      child: ScrollConfiguration(
        // 휴대폰의 기본 막대가 겹쳐 두 개로 보이지 않게 한다.
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: content,
      ),
    );
  }
}

class LargeTextScroll extends StatelessWidget {
  const LargeTextScroll({
    required this.child,
    this.gutter = 0,
    this.bar,
    super.key,
  });
  final Widget child;

  /// 막대와 글 사이의 자리. 양옆에 같이 두어 가운데가 어긋나지 않게 한다.
  final double gutter;
  final Color? bar;

  @override
  Widget build(BuildContext context) => LargeTextBar(
    color: bar,
    builder: (controller) => SingleChildScrollView(
      controller: controller,
      padding: EdgeInsets.symmetric(horizontal: gutter),
      child: child,
    ),
  );
}
