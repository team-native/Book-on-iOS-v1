import SwiftUI

struct Read365LinkView: View {
    let isSubmitting: Bool
    let serverError: String?
    let onBack: () -> Void
    let onLink: (String, String) -> Void

    @State private var read365Id = ""
    @State private var password = ""
    @State private var localError: String?

    private var canSubmit: Bool {
        !isSubmitting && !read365Id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !password.isEmpty
    }

    var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / FigmaDesign.size.width
            let backgroundColor = Color(red: 246 / 255, green: 249 / 255, blue: 242 / 255)

            ZStack(alignment: .topLeading) {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 8 * scale) {
                            FeatureAsset.Image.readingMarathonLogo.swiftUIImage
                                .resizable()
                                .scaledToFit()
                                .frame(width: 24 * scale, height: 24 * scale)
                                .padding(8 * scale)
                                .background(FeatureAsset.Color.buttonColor.swiftUIColor.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 12 * scale))
                            Text("독서마라톤")
                                .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 13 * scale))
                                .foregroundColor(FeatureAsset.Color.buttonColor.swiftUIColor)
                        }

                        Text("독서마라톤 계정 연동")
                            .font(FeatureFontFamily.Pretendard.bold.swiftUIFont(size: 26 * scale))
                            .foregroundColor(FeatureAsset.Color.textPrimary.swiftUIColor)
                            .padding(.top, 14 * scale)

                        Text("독서마라톤 계정의 아이디와 비밀번호를 입력해 주세요.")
                            .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 14 * scale))
                            .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                            .padding(.top, 8 * scale)

                        VStack(alignment: .leading, spacing: 16 * scale) {
                            Text("독서마라톤 로그인")
                                .font(FeatureFontFamily.Pretendard.semiBold.swiftUIFont(size: 13 * scale))
                                .foregroundColor(FeatureAsset.Color.textPrimary.swiftUIColor)

                            TextField("아이디", text: $read365Id)
                                .textContentType(.username)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.next)
                                .accessibilityLabel("독서마라톤 아이디")

                            SecureField("비밀번호", text: $password)
                                .textContentType(.password)
                                .submitLabel(.done)
                                .accessibilityLabel("독서마라톤 비밀번호")
                                .onSubmit(submit)

                            Text("입력한 비밀번호는 기기에 저장하지 않고 로그인 요청에만 사용합니다.")
                                .font(FeatureFontFamily.Pretendard.medium.swiftUIFont(size: 11 * scale))
                                .foregroundColor(FeatureAsset.Color.textDescription.swiftUIColor)
                        }
                        .textFieldStyle(.roundedBorder)
                        .padding(18 * scale)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20 * scale))
                        .shadow(color: .black.opacity(0.08), radius: 16 * scale, y: 6 * scale)
                        .padding(.top, 24 * scale)

                        if let message = localError ?? serverError {
                            InlineErrorText(message: message, scale: scale)
                                .padding(.top, 10 * scale)
                        }
                    }
                    .padding(.horizontal, 25 * scale)
                    .padding(.top, 56 * scale)
                    .padding(.bottom, 16 * scale)
                }

                AppBackButton(scale: scale, action: onBack)
                    .frame(width: 40 * scale, height: 40 * scale)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.08), radius: 8 * scale, y: 3 * scale)
                    .offset(x: 25 * scale, y: 6 * scale)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryButton(
                    title: isSubmitting ? "연동 중..." : "로그인 · 연동하기",
                    scale: scale,
                    isEnabled: canSubmit,
                    action: submit
                )
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, 25 * scale)
                .padding(.top, 10 * scale)
                .padding(.bottom, 8 * scale)
                .background(Color.white.ignoresSafeArea())
            }
            .background(backgroundColor.ignoresSafeArea())
        }
        // The app uses a light palette; keep the native rounded text fields from
        // inheriting a black fill when the device is in dark mode.
        .preferredColorScheme(.light)
    }

    private func submit() {
        guard !isSubmitting else { return }
        let id = read365Id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, !password.isEmpty else {
            localError = "아이디와 비밀번호를 모두 입력해 주세요."
            return
        }
        localError = nil
        onLink(id, password)
    }
}
