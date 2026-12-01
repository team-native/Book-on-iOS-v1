import CoreGraphics

enum FigmaDesign {
    static let size = CGSize(width: 393, height: 852)

    /// 세로 위치 좌표에 쓰는 배율입니다.
    /// 노치형 iPhone은 가로 배율과 같고, iPhone SE처럼 디자인보다 세로가 짧은 화면에서는
    /// 높이에 맞춰 좌표를 압축해 하단 버튼이 화면 밖으로 밀리지 않게 합니다.
    static func verticalScale(for containerSize: CGSize) -> CGFloat {
        min(containerSize.width / size.width, containerSize.height / size.height)
    }
}
