import SwiftUI

struct LearningIntroduction: View {
    private enum Step: Int, CaseIterable {
        case welcome, word, review, story, playground

        var previous: Self? { Self(rawValue: rawValue - 1) }

        var title: String {
            switch self {
            case .welcome: "به الفی خوش اومدی"
            case .word: "یک واژه رو امتحان کن"
            case .review: "الفی کی واژه‌ها رو مرور می‌کنه؟"
            case .story: "حالا همون واژه رو در داستان بخون"
            case .playground: "با واژه‌هات بازی کن"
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
    @State private var sampleRating: Rating?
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
                        case .review: review
                        case .story: story
                        case .playground: playground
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
        VStack(spacing: 4) {
            HStack {
                Button("رد کردن راهنما") { finish(false) }
                    .accessibilityIdentifier("introduction.skip")
                    .frame(minHeight: 44)
                Spacer(minLength: 12)
                if let previous = step.previous {
                    Button("قبلی") { move(to: previous) }
                        .frame(minHeight: 44)
                }
            }
            .font(PersianFont.emphasis)
            .foregroundStyle(Palette.sage)
            MascotProgressTrack(completed: step.rawValue + 1, total: Step.allCases.count, markerSize: 24)
                .accessibilityLabel("مراحل راهنمای شروع")
                .accessibilityValue("\(fa(step.rawValue + 1)) از \(fa(Step.allCases.count))")
        }
        .frame(maxWidth: 480)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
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
            Text("اول سعی کن معنی رو از حافظه‌ات پیدا کنی. در درس واقعی، بعد از دیدن معنی به الفی می‌گی یادآوریش چقدر برات سخت یا آسان بود.")
                .foregroundStyle(Palette.muted)
        }
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("هر واژه برنامهٔ مرور خودش رو داره. واژه‌ای که یادت نمیاد زودتر برمی‌گرده. اگر چند بار خوب به یادش بیاری، فاصلهٔ مرورها بیشتر می‌شه.")
            VStack(alignment: .leading, spacing: 10) {
                Text("برای واژهٔ تازه‌ای مثل ticket، یکی از پاسخ‌ها رو امتحان کن.")
                    .font(PersianFont.emphasis)
                ForEach(Rating.allCases, id: \.self) { rating in
                    Button {
                        sampleRating = rating
                    } label: {
                        Label(rating.label, systemImage: rating == sampleRating ? "checkmark.circle.fill" : "circle")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 12)
                            .background(rating == sampleRating ? Palette.tint : Palette.paper,
                                        in: RoundedRectangle(cornerRadius: 12))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Palette.sage)
                    .accessibilityAddTraits(rating == sampleRating ? .isSelected : [])
                }
                if let sampleRating {
                    Text(reviewTiming(for: sampleRating))
                        .font(PersianFont.emphasis)
                        .foregroundStyle(Palette.sage)
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
            .modifier(Panel())
            Text("در بخش «امروز»، مرورهای لازم کنار واژه‌های تازه قرار می‌گیرن. وقتی مرور زیادی داری، الفی می‌تونه تعداد واژه‌های تازهٔ اون روز رو کمتر کنه.")
                .foregroundStyle(Palette.muted)
        }
    }

    private func reviewTiming(for rating: Rating) -> String {
        let now = Date.now
        let next = Schedule(due: now).rated(rating, at: now, calendar: .current)
        if rating == .again {
            let minutes = Int(next.due.timeIntervalSince(now) / 60)
            return "مرور بعدی: حدود \(fa(minutes)) دقیقهٔ بعد."
        }
        if next.days == 1 { return "مرور بعدی: فردا." }
        return "مرور بعدی: \(fa(next.days)) روز بعد."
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
            Text("الفی دنبال داستانی هم‌سطح تو می‌گرده که واژه‌های درس امروز رو داشته باشه. می‌تونی داستان رو گوش کنی، ترجمهٔ فارسی رو ببینی و با سه پرسش درک مطلب خودت رو بسنجی.")
                .foregroundStyle(Palette.muted)
        }
    }

    private var playground: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("در «زمین بازی واژه‌ها»، واژه‌هایی رو که قبلاً خوندی به سه شکل تمرین می‌کنی: معنی، کاربرد و املا.")
            ForEach(PracticeGame.allCases) { game in
                VStack(alignment: .leading, spacing: 5) {
                    Label(game.title, systemImage: game.icon)
                        .font(DashboardFont.section)
                        .foregroundStyle(Palette.sage)
                        .accessibilityAddTraits(.isHeader)
                    Text(game.description)
                    Text(gameExample(game))
                        .font(.system(.body, design: .serif))
                        .foregroundStyle(Palette.sage)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, .leftToRight)
                }
                .modifier(Panel(padding: 12, radius: 16))
            }
            Text("می‌تونی یک دور کوتاه بازی کنی یا سراغ واژه‌های دشوار بری. بازی‌ها تمرین اضافه‌اند و زمان مرور بعدی رو تغییر نمی‌دن.")
                .foregroundStyle(Palette.muted)
        }
    }

    private func gameExample(_ game: PracticeGame) -> String {
        switch game {
        case .matching: "ticket ↔ بلیت"
        case .sentence: "I need a ___ for the train."
        case .builder: "K · T · I · C · E · T → ticket"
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
        case .word: meaningRevealed ? "آشنایی با مرور واژه‌ها" : "نمایش معنی"
        case .review: "دیدن واژه در داستان"
        case .story: "آشنایی با زمین بازی"
        case .playground: canStartLesson ? "شروع درس" : "رفتن به امروز"
        }
    }

    private func advance() {
        switch step {
        case .welcome:
            move(to: .word)
        case .word:
            if meaningRevealed {
                move(to: .review)
            } else {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    meaningRevealed = true
                }
            }
        case .review:
            move(to: .story)
        case .story:
            move(to: .playground)
        case .playground:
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
