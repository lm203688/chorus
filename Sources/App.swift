import SwiftUI

@main
struct ChorusApp: App {
    @StateObject private var progress = ChorusProgress()

    var body: some Scene {
        WindowGroup {
            ChorusRoot()
                .environmentObject(progress)
                .preferredColorScheme(.dark)
                .tint(Ink.accent)
        }
    }
}

struct ChorusRoot: View {
    private var route: String? {
        ProcessInfo.processInfo.arguments
            .first { $0.hasPrefix("--screen=") }?
            .replacingOccurrences(of: "--screen=", with: "")
    }

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()
            if let route {
                ChorusPreview(name: route)
            } else {
                ChorusHome()
            }
        }
    }
}

struct ChorusPreview: View {
    let name: String

    var body: some View {
        switch name {
        case "round":
            ChorusRoundView(game: ChorusGame.previewRound()) {}
        case "report":
            ChorusReportView(game: ChorusGame.previewReport()) {}
        case "coda":
            ChorusReportView(game: ChorusGame.previewCoda()) {}
        default:
            ChorusHome()
        }
    }
}

struct ChorusHome: View {
    @EnvironmentObject private var progress: ChorusProgress
    @State private var session: Run?

    struct Run: Identifiable {
        let id = UUID()
        let game: ChorusGame
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 13) {
                    masthead
                    startCard
                    howItWorks
                    movementList
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .frame(maxWidth: 660, alignment: .leading)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geo.size.height, alignment: .center)
            }
            .background(Ink.ground)
        }
        .fullScreenCover(item: $session) { item in
            Performing(game: item.game) { session = nil }
        }
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 6) {
            Caption(text: "COMPILE ERRORS")
            Text("CHORUS")
                .font(Face.mono(34, weight: .bold))
                .foregroundStyle(Ink.body)
            Text("The escaped patches have learned to sing. They give you one phrase per movement and will not repeat it for free. Echo it back exactly, eight times, and the archive closes.")
                .font(Face.mono(11)).foregroundStyle(Ink.dim)
                .fixedSize(horizontal: false, vertical: true)
            SheetRule().padding(.top, 4)
        }
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Caption(text: "TONIGHT'S PERFORMANCE")
                Spacer()
                Text("BEST \(progress.bestScore)")
                    .font(Face.label(10)).tracking(1.2).foregroundStyle(Ink.accent)
            }
            Text("EIGHT MOVEMENTS, ONE BREATH EACH")
                .font(Face.mono(17, weight: .semibold)).foregroundStyle(Ink.body)
            Text("A phrase is heard once and then leaves the screen. You get five wrong echoes before the patch goes silent.")
                .font(Face.mono(10)).foregroundStyle(Ink.dim)
                .fixedSize(horizontal: false, vertical: true)
            InstrumentButton(title: "LISTEN TO THE OVERTURE") {
                Tap.settle()
                session = Run(game: ChorusGame())
            }
            .padding(.top, 2)
            HStack(spacing: 14) {
                Text("RUNS \(progress.runs)")
                Text("CODAS \(progress.codas)")
                Spacer()
            }
            .font(Face.label(9)).tracking(1.1).foregroundStyle(Ink.dim)
        }
        .padding(14)
        .background(Ink.panel)
        .overlay(Rectangle().stroke(Ink.accent.opacity(0.35), lineWidth: 1))
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 8) {
            Caption(text: "HOW A MOVEMENT WORKS")
            ruleLine("1", "The phrase is shown for a moment when you listen, then it goes dark.")
            ruleLine("2", "Echo it on the seven white keys. The first wrong note is marked.")
            ruleLine("3", "A wrong echo costs one breath. At zero the run is over.")
            ruleLine("4", "A clean echo opens the next movement and gives a breath back.")
        }
        .padding(14)
        .background(Ink.panel)
    }

    private func ruleLine(_ n: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(n).font(Face.mono(11, weight: .semibold))
                .foregroundStyle(Ink.accent).frame(width: 14, alignment: .leading)
            Text(text).font(Face.mono(10)).foregroundStyle(Ink.dim)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var movementList: some View {
        VStack(alignment: .leading, spacing: 9) {
            Caption(text: "THE EIGHT MOVEMENTS")
            ForEach(ChorusGame.standardChapters) { chapter in
                HStack(spacing: 10) {
                    Text(String(format: "%02d", chapter.index + 1))
                        .font(Face.mono(10)).foregroundStyle(Ink.dim).frame(width: 22, alignment: .leading)
                    Text(chapter.title)
                        .font(Face.mono(11, weight: .medium)).foregroundStyle(Ink.body)
                    Spacer()
                    Text("KEY \(chapter.key.label) · \(chapter.length)")
                        .font(Face.label(9)).tracking(1.0).foregroundStyle(Ink.dim)
                }
                .padding(.vertical, 5)
                if chapter.index < ChorusGame.standardChapters.count - 1 {
                    Rectangle().fill(Ink.rule).frame(height: 1)
                }
            }
        }
        .padding(14)
        .background(Ink.panel)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            SheetRule()
            Text("OFFLINE · NO ACCOUNT · NO ADS · NO PURCHASES")
                .font(Face.label(9)).tracking(1.3).foregroundStyle(Ink.dim)
            Text("A Compile Errors memory game")
                .font(Face.label(9)).tracking(1.1).foregroundStyle(Ink.dim.opacity(0.7))
        }
        .padding(.top, 4)
    }
}

struct Performing: View {
    @ObservedObject var game: ChorusGame
    let onClose: () -> Void
    @EnvironmentObject private var progress: ChorusProgress

    var body: some View {
        Group {
            if game.runEnded {
                ChorusReportView(game: game) {
                    progress.record(score: game.score, coda: game.verdict == .coda)
                    onClose()
                }
            } else {
                ChorusRoundView(game: game) {
                    game.abandon()
                }
            }
        }
    }
}
