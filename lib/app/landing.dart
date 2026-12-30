import 'package:equatable/equatable.dart';

abstract final class AppPaths {
  /// 주행 중부터 반납 완료까지. 그 안의 단계는 `ReturnState`가 고른다.
  static const ride = '/ride';

  /// 주행 화면 위에 뜬다. 닫으면 하던 주행이 그대로 있다.
  static const faultReport = '$ride/report';

  /// 주행 화면 위에 뜬다. 고르거나 닫으면 주행 화면으로 돌아간다.
  static const places = '$ride/places';

  /// 주행 화면 위에 뜬다. 뒤에 반납 번호를 붙이면 기록 하나다.
  static const parkings = '$ride/parkings';

  /// 타는 자전거가 없을 때.
  static const scan = '/scan';

  /// 자전거의 QR에 적힌다. 인쇄한 뒤에는 바꿀 수 없다.
  static const bikes = '/b';
}

/// 앱 밖에서 열 수 있는 화면과 거기에 필요한 값. 여기 없는 화면은 앱 안에서만
/// 연다. 링크도 푸시도 주소로 오고, 화면은 어디서 왔는지 모른다.
/// 주소의 모양은 `docs/landing.md`에 있다.
sealed class Landing extends Equatable {
  const Landing();

  /// 여기에 없는 주소면 null이다. 도메인과 `?` 뒤는 보지 않는다.
  static Landing? tryParse(Uri link) {
    final path = link.path;
    if (path == AppPaths.ride) return const RideLanding();
    if (path == AppPaths.scan) return const ScanLanding();
    return switch (link.pathSegments) {
      [final first, final number]
          when '/$first' == AppPaths.bikes && number.isNotEmpty =>
        BikeLanding(number),
      _ => null,
    };
  }

  String get location;

  @override
  List<Object?> get props => [location];
}

final class RideLanding extends Landing {
  const RideLanding();

  @override
  String get location => AppPaths.ride;
}

final class ScanLanding extends Landing {
  const ScanLanding();

  @override
  String get location => AppPaths.scan;
}

final class BikeLanding extends Landing {
  const BikeLanding(this.number);

  /// 적힌 그대로라 아직 믿을 수 없다. 화면이 `BikeNumber`로 확인한다.
  final String number;

  @override
  String get location => '${AppPaths.bikes}/${Uri.encodeComponent(number)}';
}
