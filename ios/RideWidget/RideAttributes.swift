import ActivityKit
import Foundation

/// 앱이 정하고 잠금 화면이 그리는 주행 하나. 앱과 위젯이 함께 쓴다.
/// 문구는 앱이 고른 언어로 이미 적혀 온다.
@available(iOS 16.2, *)
struct RideAttributes: ActivityAttributes {
  enum Stage: String, Codable {
    case riding, pending, ended
  }

  struct ContentState: Codable, Hashable {
    let stage: Stage
    let title: String
    let body: String

    /// 다이내믹 아일랜드의 좁은 자리에 쓸 말.
    let brief: String?
  }

  let startedAt: Date
}
