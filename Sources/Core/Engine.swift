import Foundation


@MainActor
final class ChorusGame: ObservableObject {
    @Published private(set) var chapterIndex: Int
    @Published private(set) var breaths: Int
    @Published private(set) var input: [Note] = []
    @Published private(set) var wrongIndex: Int?
    @Published private(set) var logLine: String
    @Published private(set) var phase: ChorusPhase
    @Published private(set) var verdict: ChorusVerdict
    @Published private(set) var cleared = 0
    @Published var revealing = false

    let chapters: [Chapter]

    init(chapters: [Chapter] = ChorusGame.standardChapters,
         chapterIndex: Int = 0, breaths: Int = ChorusRules.breaths,
         input: [Note] = [], wrongIndex: Int? = nil, cleared: Int = 0,
         phase: ChorusPhase = .round, verdict: ChorusVerdict = .unfinished,
         logLine: String = "LISTEN, THEN ECHO THE PHRASE") {
        self.chapters = chapters
        self.chapterIndex = chapterIndex
        self.breaths = breaths
        self.input = input
        self.wrongIndex = wrongIndex
        self.cleared = cleared
        self.phase = phase
        self.verdict = verdict
        self.logLine = logLine
    }

    // MARK: Static content

    static let standardChapters: [Chapter] = {
        let specs: [(String, Note, [Int])] = [
            ("OVERTURE", .c, [0, 1, 2, 1]),
            ("THE FIRST PATCH", .d, [0, 2, 4, 2, 1]),
            ("COUNTERTONE", .g, [0, 1, 0, 3, 2]),
            ("THE HOLLOW PART", .a, [0, 4, 3, 4, 1, 2]),
            ("MIRROR FUGUE", .e, [0, 2, 1, 5, 4, 1, 0]),
            ("THE LOW DOOR", .b, [0, 3, 1, 4, 2, 5, 4, 0]),
            ("STRETCH", .f, [0, 5, 2, 4, 1, 3, 5, 4, 2]),
            ("CODA", .c, [0, 1, 3, 2, 4, 1, 5, 3, 4, 2])
        ]
        return specs.enumerated().map { offset, spec in
            Chapter(index: offset, title: spec.0, key: spec.1,
                    motif: spec.2.map { spec.1.raised($0) })
        }
    }()

    // MARK: Derived state

    var chapter: Chapter { chapters[min(chapterIndex, chapters.count - 1)] }

    var runEnded: Bool { phase == .report }

    var remaining: Int { max(0, chapter.length - input.count) }

    var score: Int {
        let base = cleared * ChorusRules.scorePerChapter + breaths * ChorusRules.scorePerBreath
        return max(0, base - (wrongIndex == nil ? 0 : 3))
    }

    func isAnswered(_ slot: Int) -> Bool { slot < input.count }

    func noteLabel(at slot: Int) -> String {
        guard slot < input.count else { return "?" }
        return input[slot].label
    }

    // MARK: Actions

    func listen() {
        guard !runEnded else { return }
        logLine = ChorusText.listened
        revealing = true
    }

    func stopListening() {
        revealing = false
    }

    func clearInput() {
        guard !runEnded else { return }
        input = []
        wrongIndex = nil
        logLine = ChorusText.short
    }

    func tap(_ note: Note) {
        guard !runEnded, input.count < chapter.length else { return }
        revealing = false
        input.append(note)
        wrongIndex = nil
        if input.count == chapter.length {
            judge()
        } else {
            logLine = ChorusText.short
        }
    }

    func judge() {
        let expected = chapter.motif
        if let mismatch = Array(zip(expected, input)).firstIndex(where: { $0 != $1 }) {
            wrongIndex = mismatch
            breaths = max(0, breaths - 1)
            input = []
            if breaths == 0 {
                phase = .report
                verdict = .lost
                logLine = "THE PATCH KEEPS ITS OWN TUNE"
            } else {
                logLine = ChorusText.wrongNote(at: mismatch)
            }
            return
        }
        cleared += 1
        wrongIndex = nil
        input = []
        if cleared >= chapters.count {
            phase = .report
            verdict = .coda
            logLine = "EIGHT MOVEMENTS, EIGHT ECHOES"
            return
        }
        chapterIndex = min(chapterIndex + 1, chapters.count - 1)
        breaths = min(ChorusRules.breaths, breaths + 1)
        logLine = ChorusText.exact + " · " + ChorusText.opened
    }

    func abandon() {
        guard !runEnded else { return }
        phase = .report
        verdict = .lost
        logLine = "THE MOVEMENT IS LEFT OPEN"
    }

    // MARK: Fixtures

    static func previewRound() -> ChorusGame {
        ChorusGame(chapterIndex: 3, breaths: 3, input: [.a, .d],
                   cleared: 3, logLine: "THE HOLLOW PART IS LISTENING")
    }

    static func previewReport() -> ChorusGame {
        ChorusGame(chapterIndex: 5, breaths: 0, cleared: 5,
                   phase: .report, verdict: .lost, logLine: "NO BREATH LEFT")
    }

    static func previewCoda() -> ChorusGame {
        ChorusGame(chapterIndex: 7, breaths: 2, cleared: 8, phase: .report,
                   verdict: .coda, logLine: "EIGHT MOVEMENTS, EIGHT ECHOES")
    }
}
