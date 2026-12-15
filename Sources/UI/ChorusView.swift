import SwiftUI

struct ChorusRoundView: View {
    @ObservedObject var game: ChorusGame
    let onDone: () -> Void

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                header
                Spacer(minLength: 10)
                phrase
                Spacer(minLength: 10)
                keyboard
                Spacer(minLength: 8)
                footer
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: 660)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(minHeight: geo.size.height)
            .background(Ink.ground)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Caption(text: "MOVEMENT \(game.chapterIndex + 1) / \(ChorusRules.chapters)")
                Spacer()
                Text("BREATH \(game.breaths)")
                    .font(Face.label(10)).tracking(1.2)
                    .foregroundStyle(game.breaths <= 1 ? Ink.alarm : Ink.dim)
            }
            Text(game.chapter.title)
                .font(Face.mono(21, weight: .bold))
                .foregroundStyle(Ink.body)
            HStack(spacing: 8) {
                Text("KEY \(game.chapter.key.label)")
                    .font(Face.label(9)).tracking(1.2).foregroundStyle(Ink.accent)
                Text("PHRASE \(game.chapter.length)")
                    .font(Face.label(9)).tracking(1.2).foregroundStyle(Ink.dim)
                Spacer()
                Text("ECHOED \(game.cleared)")
                    .font(Face.label(9)).tracking(1.2).foregroundStyle(Ink.dim)
            }
        }
    }

    private var phrase: some View {
        VStack(spacing: 14) {
            Text(game.revealing ? "HEARING IT NOW" : "WHAT YOU HAVE ECHOED")
                .font(Face.label(9)).tracking(1.3).foregroundStyle(Ink.dim)

            HStack(spacing: 8) {
                ForEach(0..<game.chapter.length, id: \.self) { slot in
                    Text(slotText(slot))
                        .font(Face.mono(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(slotBackground(slot))
                        .overlay(Rectangle().stroke(slotStroke(slot), lineWidth: 1))
                        .foregroundStyle(slotColour(slot))
                }
            }
            .frame(maxWidth: .infinity)

            Button {
                game.listen()
            } label: {
                Text(game.revealing ? "HEARING…" : "LISTEN AGAIN")
                    .font(Face.mono(12, weight: .semibold))
                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background(Ink.panel)
                    .overlay(Rectangle().stroke(Ink.accent.opacity(0.45), lineWidth: 1))
                    .foregroundStyle(Ink.accent)
            }
            .buttonStyle(.plain)
            .disabled(game.revealing)
        }
        .task(id: game.revealing) {
            guard game.revealing else { return }
            try? await Task.sleep(nanoseconds: UInt64(ChorusRules.revealSeconds * 1_000_000_000))
            if !Task.isCancelled { game.stopListening() }
        }
    }

    private func slotText(_ slot: Int) -> String {
        if game.revealing, slot < game.chapter.length {
            return game.chapter.motif[slot].label
        }
        return game.noteLabel(at: slot)
    }

    private func slotBackground(_ slot: Int) -> Color {
        if game.wrongIndex == slot { return Ink.alarm.opacity(0.14) }
        if game.isAnswered(slot) { return Ink.panelLift }
        return Ink.panel
    }

    private func slotStroke(_ slot: Int) -> Color {
        if game.wrongIndex == slot { return Ink.alarm.opacity(0.7) }
        if game.isAnswered(slot) { return Ink.latent.opacity(0.5) }
        return Ink.rule
    }

    private func slotColour(_ slot: Int) -> Color {
        if game.wrongIndex == slot { return Ink.alarm }
        if game.isAnswered(slot) { return Ink.body }
        return Ink.dim.opacity(0.6)
    }

    private var keyboard: some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(Note.allCases) { note in
                    Button {
                        game.tap(note)
                    } label: {
                        Text(note.label)
                            .font(Face.mono(20, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 58)
                            .background(Ink.panelLift)
                            .overlay(Rectangle().stroke(Ink.rule, lineWidth: 1))
                            .foregroundStyle(Ink.body)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    game.clearInput()
                } label: {
                    Text("CLEAR")
                        .font(Face.label(9)).tracking(1.2)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .overlay(Rectangle().stroke(Ink.rule, lineWidth: 1))
                        .foregroundStyle(Ink.dim)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            SheetRule()
            Text(game.logLine)
                .font(Face.label(10)).tracking(1.0)
                .foregroundStyle(game.wrongIndex == nil ? Ink.dim : Ink.alarm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)
            HStack {
                Text("LEFT \(game.remaining)")
                    .font(Face.label(9)).tracking(1.1).foregroundStyle(Ink.dim)
                Spacer()
                Button {
                    game.abandon()
                } label: {
                    Text("LEAVE THE MOVEMENT")
                        .font(Face.label(9)).tracking(1.2)
                        .foregroundStyle(Ink.dim.opacity(0.7))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct ChorusReportView: View {
    @ObservedObject var game: ChorusGame
    let onDone: () -> Void

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Caption(text: "CHORUS REPORT")
                    Text(game.verdict.title)
                        .font(Face.mono(24, weight: .bold))
                        .foregroundStyle(game.verdict == .coda ? Ink.ok : Ink.alarm)
                    Text(game.verdict.line)
                        .font(Face.mono(11)).foregroundStyle(Ink.dim)
                        .fixedSize(horizontal: false, vertical: true)
                    SheetRule()
                    HStack(spacing: 18) {
                        stat("MOVEMENTS", game.cleared)
                        stat("BREATH", game.breaths)
                        stat("SCORE", game.score)
                    }
                    SheetRule()
                    InstrumentButton(title: "OPEN THE FIRST MOVEMENT") {
                        onDone()
                    }
                    .padding(.top, 4)
                }
                .padding(18)
                .frame(maxWidth: 660, alignment: .leading)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geo.size.height, alignment: .center)
            }
        }
        .background(Ink.ground)
    }

    private func stat(_ label: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(Face.label(8)).tracking(1.1).foregroundStyle(Ink.dim)
            Text("\(value)").font(Face.mono(18, weight: .semibold)).foregroundStyle(Ink.body)
        }
    }
}
