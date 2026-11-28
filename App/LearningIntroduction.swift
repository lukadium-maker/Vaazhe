import SwiftUI

struct LearningIntroduction: View {
    private enum Step: Int, CaseIterable {
        case welcome, word, story

        var title: String {
            switch self {
            case .welcome: "به الفی خوش اومدی"
            case .word: "یک واژه رو امتحان کن"
            case .story: "حالا همون واژه رو در داستان بخون"
            }
        }
    }

    let canStartLesson: Bool
    let finish: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("voice", store: .standard) private var voice = EnglishAccent.american.rawValue
    @AppStorage("slowPronunciation", store: .standard) private var slowPronunciation = false
    @State private var step: Step = .welcome
    @State private var meaningRevealed = false
    @State private var storyMeaningVisible = false
    @State private var audioOwner = UUID()
    @State private var audioError: String?

    var body: some View {
        VStack(spacing: 0) {
            controls
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(step.title)
                            .font(HeadingFont.large)
                            .accessibilityAddTraits(.isHeader)
                            .id("introduction-heading")
                        switch step {
                        case .welcome: welcome
                        case .word: word
                        case .story: story
                        }
                    }
                    .frame(maxWidth: 480, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                }
                .onChange(of: step) { _, _ in scroll.scrollTo("introduction-heading", anchor: .top) }
            }
            Button(primaryTitle, action: advance)
                .buttonStyle(PrimaryButton())
                .accessibilityIdentifier("introduction.continue")
                .frame(maxWidth: 480)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
        }
        .background(Palette.paper.ignoresSafeArea())
        .foregroundStyle(Palette.ink)
        .onDisappear { PronunciationService.shared.stop(for: audioOwner) }
    }

    private var controls: some View {
        HStack {
            Button("رد کردن راهنما") { finish(false) }
                .accessibilityIdentifier("introduction.skip")
                .frame(minHeight: 44)
            Spacer(minLength: 12)
            if step != .welcome {
                Button("قبلی") { move(to: step == .story ? .word : .welcome) }
                    .frame(minHeight: 44)
            }
        }
        .font(PersianFont.emphasis)
        .foregroundStyle(Palette.sage)
        .frame(maxWidth: 480)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            ProgressView(value: Double(step.rawValue + 1), total: Double(Step.allCases.count))
                .accessibilityLabel("مراحل راهنمای شروع")
                .frame(maxWidth: 480)
                .padding(.horizontal, 24)
        }
        .padding(.bottom, 4)
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            ElphyMascotView(mood: .welcome, size: 126, animatesAppearance: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .modifier(Panel(fill: Palette.tint))
            Text("چند واژه یاد بگیر و همون‌ها رو در یک داستان بخون.")
                .font(PersianFont.meaning)
            Text("هر روز چند واژهٔ تازه یاد می‌گیری و واژه‌های قبلی رو وقتی نوبت مرورشون می‌رسه تمرین می‌کنی.")
                .foregroundStyle(Palette.muted)
        }
    }

    private var word: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("معنی واژه رو به یاد بیار، بعد معنی فارسی رو ببین.")
                .foregroundStyle(Palette.muted)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("ticket")
                        .font(.system(.largeTitle, design: .serif).weight(.semibold))
                    Spacer()
                    Button(action: playTicket) {
                        Image(systemName: "speaker.wave.2")
                            .font(.title3)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("شنیدن تلفظ واژه")
                }
                .environment(\.layoutDirection, .leftToRight)

                if meaningRevealed {
                    Text("بلیت").font(PersianFont.meaning)
                }
                if let audioError {
                    Text(audioError).font(PersianFont.subheadline).foregroundStyle(Palette.muted)
                }
            }
            .modifier(Panel())
            Text("در درس واقعی، بعد از دیدن معنی می‌گی واژه رو چقدر خوب به یاد آوردی. الفی با توجه به پاسخت زمان مرور بعدی رو تنظیم می‌کنه.")
                .foregroundStyle(Palette.muted)
        }
    }

    private var story: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image("story_elfy-reading-01_cover")
                .resizable()
                .scaledToFill()
                .frame(height: 148)
                .frame(maxWidth: .infinity)
                .clipped()
                .clipShape(.rect(cornerRadius: 18))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text("قطار صبح زود").font(DashboardFont.section)
                Text(passage)
                    .font(.system(.title3, design: .serif))
                    .tint(Palette.readingToday)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                    .environment(\.openURL, OpenURLAction { _ in
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            storyMeaningVisible.toggle()
                        }
                        return .handled
                    })
                if storyMeaningVisible {
                    Text("بلیت").font(PersianFont.meaning).foregroundStyle(Palette.readingToday)
                } else {
                    Text("روی واژهٔ زیرخط‌دار بزن تا معنیش رو ببینی.")
                        .font(PersianFont.subheadline)
                        .foregroundStyle(Palette.muted)
                }
            }
            .modifier(Panel())
            Text("بعد از درس، الفی داستانی پیشنهاد می‌ده تا واژه‌هایی رو که یاد گرفتی در جمله‌های واقعی ببینی.")
                .foregroundStyle(Palette.muted)
        }
    }

    private var passage: AttributedString {
        var text = AttributedString("Mina has a ticket for the morning train.")
        if let ticket = text.range(of: "ticket") {
            text[ticket].link = URL(string: "elphy://introduction/ticket")
            text[ticket].foregroundColor = Palette.readingToday
            text[ticket].underlineStyle = .single
        }
        return text
    }

    private var primaryTitle: String {
        switch step {
        case .welcome: "امتحان یک واژه"
        case .word: meaningRevealed ? "دیدن واژه در داستان" : "نمایش معنی"
        case .story: canStartLesson ? "شروع درس" : "رفتن به امروز"
        }
    }

    private func advance() {
        switch step {
        case .welcome:
            move(to: .word)
        case .word:
            if meaningRevealed {
                move(to: .story)
            } else {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    meaningRevealed = true
                }
            }
        case .story:
            finish(canStartLesson)
        }
    }

    private func move(to next: Step) {
        PronunciationService.shared.stop(for: audioOwner)
        audioError = nil
        step = next
    }

    private func playTicket() {
        audioError = nil
        do {
            try PronunciationService.shared.speak("ticket", accent: .preferred(voice), slowly: slowPronunciation,
                                                  owner: audioOwner) { audioError = $0.message }
        } catch {
            audioError = error.message
        }
    }
}
