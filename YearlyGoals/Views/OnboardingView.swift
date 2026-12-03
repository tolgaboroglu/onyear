import SwiftUI

struct OnboardingView: View {
    let onFinish: () -> Void

    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.system.rawValue
    @State private var currentPage = 0
    @State private var ringProgress: Double = 0.24
    @State private var feedbackTrigger = 0

    private let totalPages = 3

    private var isEnglishSelected: Bool {
        if appLanguageRaw == AppLanguage.en.rawValue { return true }
        if appLanguageRaw == AppLanguage.tr.rawValue { return false }
        return Locale.current.language.languageCode?.identifier != "tr"
    }

    private var step3TitleKey: String {
        #if os(macOS)
        return "onboarding.mac.step3.title"
        #else
        return "onboarding.step3.title"
        #endif
    }

    private var step3BodyKey: String {
        #if os(macOS)
        return "onboarding.mac.step3.body"
        #else
        return "onboarding.step3.body"
        #endif
    }

    var body: some View {
        let _ = appLanguageRaw
        #if os(macOS)
        macDesktopBody
        #else
        iosMobileBody
        #endif
    }

    // MARK: - iOS Layout
    private var iosMobileBody: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 12)

            #if os(iOS)
            TabView(selection: $currentPage) {
                stepOneView.tag(0)
                stepTwoView.tag(1)
                stepThreeView.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: currentPage)
            #endif

            bottomControls
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
                .padding(.top, 12)
        }
        .background(AppPalette.groupedBackground.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).delay(0.25)) {
                ringProgress = 0.78
            }
        }
    }

    // MARK: - macOS Widescreen Desktop Layout
    #if os(macOS)
    private var macDesktopBody: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 28)
                .padding(.top, 18)

            Spacer(minLength: 16)

            HStack(spacing: 40) {
                // Left visual stage
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    AppPalette.accent.opacity(0.14),
                                    AppPalette.accent.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .strokeBorder(AppPalette.accent.opacity(0.16), lineWidth: 1)
                        )

                    Group {
                        switch currentPage {
                        case 0: stepOneVisual
                        case 1: stepTwoVisual.padding(.horizontal, 24)
                        default: stepThreeVisual
                        }
                    }
                    .id(currentPage)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                .frame(width: 340, height: 340)

                // Right copy & controls column
                VStack(alignment: .leading, spacing: 20) {
                    Text("\(currentPage + 1) / \(totalPages)")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(AppPalette.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppPalette.accent.opacity(0.12), in: Capsule())

                    VStack(alignment: .leading, spacing: 12) {
                        Text(currentTitle)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .fixedSize(horizontal: false, vertical: true)

                        Text(currentBody)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .id("copy-\(currentPage)")
                    .transition(.opacity)

                    Spacer(minLength: 12)

                    HStack(spacing: 8) {
                        ForEach(0..<totalPages, id: \.self) { index in
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    currentPage = index
                                }
                            } label: {
                                Capsule()
                                    .fill(index == currentPage ? AppPalette.accent : Color.secondary.opacity(0.28))
                                    .frame(width: index == currentPage ? 28 : 8, height: 8)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 12) {
                        if currentPage > 0 {
                            Button {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                    currentPage -= 1
                                }
                            } label: {
                                Text(L10n.string("onboarding.back"))
                                    .font(.headline)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 12)
                                    .background(AppPalette.cardBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            if currentPage < totalPages - 1 {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                    currentPage += 1
                                }
                            } else {
                                onFinish()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Text(
                                    currentPage < totalPages - 1
                                        ? L10n.string("onboarding.next")
                                        : L10n.string("onboarding.get_started")
                                )
                                .font(.headline)

                                if currentPage < totalPages - 1 {
                                    Image(systemName: "arrow.right")
                                        .font(.subheadline.weight(.bold))
                                }
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 26)
                            .padding(.vertical, 12)
                            .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(.return, modifiers: [])
                    }
                }
                .frame(maxWidth: 360, alignment: .leading)
                .frame(height: 340)
            }
            .padding(.horizontal, 40)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: currentPage)

            Spacer(minLength: 24)
        }
        .background(AppPalette.groupedBackground.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).delay(0.25)) {
                ringProgress = 0.78
            }
        }
    }

    private var currentTitle: String {
        switch currentPage {
        case 0: return L10n.string("onboarding.step1.title")
        case 1: return L10n.string("onboarding.step2.title")
        default: return L10n.string(step3TitleKey)
        }
    }

    private var currentBody: String {
        switch currentPage {
        case 0: return L10n.string("onboarding.step1.body")
        case 1: return L10n.string("onboarding.step2.body")
        default: return L10n.string(step3BodyKey)
        }
    }
    #endif

    private var topBar: some View {
        HStack {
            HStack(spacing: 2) {
                languagePillButton(title: "TR", target: .tr, isActive: !isEnglishSelected)
                languagePillButton(title: "EN", target: .en, isActive: isEnglishSelected)
            }
            .padding(3)
            .background(AppPalette.cardBackground, in: Capsule())

            Spacer()

            if currentPage < totalPages - 1 {
                Button(L10n.string("onboarding.skip")) {
                    feedbackTrigger += 1
                    onFinish()
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)
            }
        }
        .frame(height: 36)
    }

    private func languagePillButton(title: String, target: AppLanguage, isActive: Bool) -> some View {
        Button {
            feedbackTrigger += 1
            appLanguageRaw = target.rawValue
        } label: {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(isActive ? .white : .secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isActive ? AppPalette.accent : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step Visuals
    private var stepOneVisual: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .stroke(AppPalette.accent.opacity(0.14), lineWidth: 16)

                Circle()
                    .trim(from: 0, to: ringProgress)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.60, green: 0.74, blue: 0.98),
                                Color(red: 0.20, green: 0.36, blue: 0.88),
                                Color(red: 0.08, green: 0.14, blue: 0.42)
                            ]),
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(300)
                        ),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                Text(String(YearHelpers.defaultYear()))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            .frame(width: 152, height: 152)

            OnyearLogoView(progress: ringProgress, fontSize: 30)
        }
    }

    private var stepTwoVisual: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppPalette.success)
                        .frame(width: 26, height: 26)
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.string("onboarding.preview.one_time"))
                        .font(.subheadline.weight(.semibold))
                        .strikethrough(true, color: .secondary)
                        .foregroundStyle(.secondary)
                    Label(GoalCategory.career.localizedTitle, systemImage: GoalCategory.career.systemImage)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(GoalCategory.career.tintColor)
                }
                Spacer()
            }
            .padding(14)
            .background(AppPalette.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Circle()
                        .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 2)
                        .frame(width: 26, height: 26)

                    Text(L10n.string("template.read_books"))
                        .font(.subheadline.weight(.semibold))

                    Spacer()

                    Text("8 / 12")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(GoalCategory.learning.tintColor)
                }

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.16))
                        Capsule()
                            .fill(GoalCategory.learning.tintColor)
                            .frame(width: proxy.size.width * (8.0 / 12.0))
                    }
                }
                .frame(height: 7)
            }
            .padding(14)
            .background(AppPalette.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var stepThreeVisual: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                Circle()
                    .fill(AppPalette.accent.opacity(0.14))
                    .frame(width: 142, height: 142)

                #if os(macOS)
                Image(systemName: "laptopcomputer")
                    .font(.system(size: 58, weight: .light))
                    .foregroundStyle(AppPalette.accent)
                #else
                Image(systemName: "iphone.gen3")
                    .font(.system(size: 62, weight: .light))
                    .foregroundStyle(AppPalette.accent)
                #endif
            }

            ZStack {
                Circle()
                    .fill(AppPalette.success)
                    .frame(width: 44, height: 44)
                    .shadow(color: AppPalette.success.opacity(0.35), radius: 8, y: 4)
                Image(systemName: "lock.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
            }
            .offset(x: 4, y: 4)
        }
    }

    // MARK: - iOS Full Pages
    private var stepOneView: some View {
        VStack(spacing: 28) {
            Spacer()
            stepOneVisual
            VStack(spacing: 12) {
                Text(L10n.string("onboarding.step1.title"))
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(L10n.string("onboarding.step1.body"))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private var stepTwoView: some View {
        VStack(spacing: 28) {
            Spacer()
            stepTwoVisual.padding(.horizontal, 28)
            VStack(spacing: 12) {
                Text(L10n.string("onboarding.step2.title"))
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(L10n.string("onboarding.step2.body"))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private var stepThreeView: some View {
        VStack(spacing: 28) {
            Spacer()
            stepThreeVisual
            VStack(spacing: 12) {
                Text(L10n.string(step3TitleKey))
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(L10n.string(step3BodyKey))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private var bottomControls: some View {
        VStack(spacing: 20) {
            HStack(spacing: 8) {
                ForEach(0..<totalPages, id: \.self) { index in
                    Capsule()
                        .fill(index == currentPage ? AppPalette.accent : Color.secondary.opacity(0.28))
                        .frame(width: index == currentPage ? 24 : 8, height: 8)
                        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: currentPage)
                }
            }

            Button {
                feedbackTrigger += 1
                if currentPage < totalPages - 1 {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
                        currentPage += 1
                    }
                } else {
                    onFinish()
                }
            } label: {
                HStack(spacing: 8) {
                    Text(
                        currentPage < totalPages - 1
                            ? L10n.string("onboarding.next")
                            : L10n.string("onboarding.get_started")
                    )
                    .font(.headline)

                    if currentPage < totalPages - 1 {
                        Image(systemName: "arrow.right")
                            .font(.subheadline.weight(.bold))
                    }
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: feedbackTrigger)
        }
    }
}
