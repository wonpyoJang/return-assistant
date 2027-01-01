import ActivityKit
import SwiftUI
import WidgetKit

/// 잠금 화면과 다이내믹 아일랜드의 주행. 누르면 앱이 열린다. 반납에는 사진이
/// 필요하므로 여기서 반납하는 버튼은 두지 않는다.
@main
struct RideWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: RideAttributes.self) { context in
      RideCard(startedAt: context.attributes.startedAt, now: context.state)
    } dynamicIsland: { context in
      island(startedAt: context.attributes.startedAt, now: context.state)
    }
  }

  private func island(startedAt: Date, now: RideAttributes.ContentState) -> DynamicIsland {
    DynamicIsland {
      DynamicIslandExpandedRegion(.leading) {
        StageIcon(
          stage: now.stage, size: 42,
          color: now.stage == .pending ? .onWarning : .infoDark,
          ground: now.stage == .pending ? .warning : .infoGroundDark)
      }
      DynamicIslandExpandedRegion(.trailing) {
        if now.stage == .riding {
          Elapsed(since: startedAt)
            .font(.system(size: 28, weight: .semibold))
            .frame(maxHeight: .infinity)
        }
      }
      DynamicIslandExpandedRegion(.bottom) {
        StageWords(now: now, quiet: .onSurfaceQuietDark)
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
    } compactLeading: {
      SmallIcon(now: now)
    } compactTrailing: {
      Group {
        if now.stage == .riding {
          Elapsed(since: startedAt).frame(maxWidth: 52)
        } else if let brief = now.brief {
          Text(brief)
        }
      }
      .font(.system(size: 14, weight: .semibold))
      .foregroundStyle(now.stage.onBlack)
    } minimal: {
      SmallIcon(now: now)
    }
    .keylineTint(now.stage.onBlack)
  }
}

private struct RideCard: View {
  let startedAt: Date
  let now: RideAttributes.ContentState

  @Environment(\.colorScheme) private var scheme
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    let isDark = scheme == .dark
    let isPending = now.stage == .pending
    let text: Color = isPending ? .onWarning : isDark ? .onSurfaceDark : .onSurface
    let quiet: Color =
      isPending || contrast == .increased
      ? text : isDark ? .onSurfaceQuietDark : .onSurfaceQuiet
    HStack(spacing: 12) {
      StageIcon(
        stage: now.stage, size: 44,
        color: isPending ? .warning : isDark ? .infoDark : .info,
        ground: isPending ? .onWarning : isDark ? .infoGroundDark : .infoGround)
      StageWords(now: now, quiet: quiet)
      Spacer(minLength: 0)
      if now.stage == .riding {
        Elapsed(since: startedAt)
          .font(.system(size: 34, weight: .semibold))
          .frame(maxWidth: 130)
      }
    }
    .foregroundStyle(text)
    // 잠금 화면의 카드는 160포인트에서 잘려, 더 키우면 할 일이 보이지 않는다.
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .padding(.horizontal, 18)
    .padding(.vertical, 16)
    .activityBackgroundTint(isPending ? .warning : isDark ? .surfaceDark : .surface)
    .activitySystemActionForegroundColor(text)
  }
}

private struct StageWords: View {
  let now: RideAttributes.ContentState
  let quiet: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(now.title).font(.headline)
      Text(now.body).font(.subheadline.weight(.medium)).foregroundStyle(quiet)
    }
    .minimumScaleFactor(0.7)
    .accessibilityElement(children: .combine)
  }
}

/// 아이폰이 스스로 흐르게 하는 시간. 앱이 꺼져도 멈추지 않는다.
private struct Elapsed: View {
  let since: Date

  var body: some View {
    Text(since, style: .timer)
      .monospacedDigit()
      .multilineTextAlignment(.trailing)
      .lineLimit(1)
      .minimumScaleFactor(0.5)
  }
}

private struct StageIcon: View {
  let stage: RideAttributes.Stage
  let size: CGFloat
  let color: Color
  let ground: Color

  var body: some View {
    Image(systemName: stage.symbol)
      .font(.system(size: size * 0.45, weight: .semibold))
      .foregroundStyle(color)
      .frame(width: size, height: size)
      .background(Circle().fill(ground))
      .accessibilityHidden(true)
  }
}

private struct SmallIcon: View {
  let now: RideAttributes.ContentState

  var body: some View {
    Image(systemName: now.stage.symbol)
      .foregroundStyle(now.stage.onBlack)
      .accessibilityLabel(now.title)
  }
}

extension RideAttributes.Stage {
  fileprivate var symbol: String {
    switch self {
    case .riding: "bicycle"
    case .pending: "exclamationmark.triangle"
    case .ended: "checkmark"
    }
  }

  /// 다이내믹 아일랜드의 바탕은 늘 검다.
  fileprivate var onBlack: Color { self == .pending ? .warning : .infoDark }
}
