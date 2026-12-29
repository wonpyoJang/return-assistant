/// 이용자가 고르는 고장 난 곳.
enum FaultPart {
  brake(unsafe: true),
  wheel(unsafe: true),
  handlebarOrSeat(unsafe: true),
  pedalOrChain(unsafe: false),
  batteryOrMotor(unsafe: false),
  other(unsafe: false);

  const FaultPart({required this.unsafe});

  /// 고장 난 채로 타면 넘어지거나 멈추지 못할 수 있다.
  final bool unsafe;
}
