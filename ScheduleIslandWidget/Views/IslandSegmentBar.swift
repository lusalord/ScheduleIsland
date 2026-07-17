import SwiftUI

struct IslandSegmentBar: View {
    let colors: [String]
    let activeIndex: Int
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            let count = max(colors.count, 1)
            let spacing: CGFloat = 3
            let totalSpacing = spacing * CGFloat(count - 1)
            let width = max((geo.size.width - totalSpacing) / CGFloat(count), 4)
            ZStack(alignment: .leading) {
                HStack(spacing: spacing) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { _, token in
                        Capsule()
                            .fill(BlockColorPalette.color(for: token))
                            .frame(width: width, height: geo.size.height)
                    }
                }
                let clamped = min(max(progress, 0), 1)
                let needleX = CGFloat(min(activeIndex, count - 1)) * (width + spacing) + width * clamped
                Capsule()
                    .fill(Color.white)
                    .frame(width: 2.5, height: geo.size.height + 4)
                    .offset(x: max(0, needleX - 1.25), y: -2)
            }
        }
    }
}
