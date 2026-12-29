import 'package:flutter/material.dart';

/// 양 끝에 놓고, 글자가 커서 한 줄에 안 들어가면 다음 줄로 내린다.
class EndsRow extends StatelessWidget {
  const EndsRow({required this.start, required this.end, super.key});
  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [start, end],
      ),
    );
  }
}
