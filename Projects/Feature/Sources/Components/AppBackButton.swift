import SwiftUI

struct AppBackButton: View {
    var scale: CGFloat = 1
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 19 * scale, weight: .semibold))
                .foregroundColor(.black)
                .frame(width: 40 * scale, height: 40 * scale)
                // .plain 스타일은 아이콘 획만 터치되므로 프레임 전체를 터치 영역으로 지정합니다.
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("뒤로가기")
    }
}
