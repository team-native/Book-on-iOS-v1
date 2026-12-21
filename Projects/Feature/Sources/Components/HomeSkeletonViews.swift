import SwiftUI

private struct HomeSkeletonBlock: View {
    let width: CGFloat
    let height: CGFloat
    let radius: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDimmed = false

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(Color(red: 235 / 255, green: 235 / 255, blue: 239 / 255))
            .frame(width: width, height: height)
            .opacity(isDimmed ? 0.55 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    isDimmed = true
                }
            }
            .accessibilityHidden(true)
    }
}

struct HomeNoticeSkeleton: View {
    let scale: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack(spacing: 12 * scale) {
                HomeSkeletonBlock(width: 36 * scale, height: 36 * scale, radius: 10 * scale)
                VStack(alignment: .leading, spacing: 5 * scale) {
                    HomeSkeletonBlock(width: 80 * scale, height: 14 * scale, radius: 4 * scale)
                    HomeSkeletonBlock(width: 58 * scale, height: 10 * scale, radius: 4 * scale)
                }
                Spacer()
            }
            HomeSkeletonBlock(width: 240 * scale, height: 18 * scale, radius: 4 * scale)
            HomeSkeletonBlock(width: 278 * scale, height: 12 * scale, radius: 4 * scale)
            HomeSkeletonBlock(width: 192 * scale, height: 12 * scale, radius: 4 * scale)
        }
        .padding(18 * scale)
        .frame(width: 340 * scale, height: 184 * scale, alignment: .topLeading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20 * scale))
        .shadow(color: .black.opacity(0.15), radius: 10 * scale, x: scale, y: scale)
        .accessibilityLabel("도서부 공지를 불러오는 중")
    }
}

struct HomeRecommendationSkeleton: View {
    let scale: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: 16 * scale) {
            ForEach(0..<3, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 8 * scale) {
                    HomeSkeletonBlock(width: 94 * scale, height: 160 * scale, radius: 4 * scale)
                    HomeSkeletonBlock(width: 106 * scale, height: 12 * scale, radius: 4 * scale)
                    HomeSkeletonBlock(width: 72 * scale, height: 10 * scale, radius: 4 * scale)
                }
                .frame(width: 118 * scale, alignment: .leading)
            }
        }
        .accessibilityLabel("추천 도서를 불러오는 중")
    }
}

struct HomePopularSkeleton: View {
    let scale: CGFloat

    var body: some View {
        HStack(spacing: 16 * scale) {
            ForEach(0..<2, id: \.self) { _ in
                HStack(spacing: 8 * scale) {
                    HomeSkeletonBlock(width: 50 * scale, height: 64 * scale, radius: 10 * scale)
                    VStack(alignment: .leading, spacing: 10 * scale) {
                        HomeSkeletonBlock(width: 115 * scale, height: 12 * scale, radius: 4 * scale)
                        HomeSkeletonBlock(width: 85 * scale, height: 10 * scale, radius: 4 * scale)
                    }
                    Spacer(minLength: 0)
                }
                .padding(6 * scale)
                .frame(width: 206 * scale, height: 76 * scale)
                .background(Color(red: 251 / 255, green: 251 / 255, blue: 252 / 255))
                .clipShape(RoundedRectangle(cornerRadius: 12 * scale))
            }
        }
        .accessibilityLabel("인기 도서를 불러오는 중")
    }
}
