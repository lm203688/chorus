import Foundation

enum Note: Int, CaseIterable, Identifiable, Comparable {
    case c = 0, d, e, f, g, a, b

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .c: return "C"
        case .d: return "D"
        case .e: return "E"
        case .f: return "F"
        case .g: return "G"
        case .a: return "A"
        case .b: return "B"
        }
    }

    /// One step up on the white keys, wrapping back to C.
    func raised(_ steps: Int) -> Note {
        let all = Note.allCases
        let start = all.firstIndex(of: self) ?? 0
        return all[(start + steps % all.count + all.count) % all.count]
    }

    static func < (lhs: Note, rhs: Note) -> Bool { lhs.rawValue < rhs.rawValue }
}

struct Chapter: Identifiable {
    let index: Int
    let title: String
    let key: Note
    let motif: [Note]

    var id: Int { index }
    var length: Int { motif.count }
}

enum ChorusPhase {
    case round
    case report
}

enum ChorusVerdict: Equatable {
    case unfinished
    case lost
    case coda

    var title: String {
        switch self {
        case .unfinished: return "UNFINISHED"
        case .lost: return "THE PATCH WENT SILENT"
        case .coda: return "CODA"
        }
    }

    var line: String {
        switch self {
        case .unfinished: return "The movement is still open."
        case .lost: return "No breath left to answer with. The escaped patch keeps its own tune and the archive stays incomplete."
        case .coda: return "Eight movements echoed exactly. The archive closes on its own melody."
        }
    }
}

enum ChorusRules {
    static let breaths = 5
    static let chapters = 8
    static let revealSeconds = 1.4
    static let scorePerChapter = 25
    static let scorePerBreath = 5
}

enum ChorusText {
    static func wrongNote(at index: Int) -> String {
        "NOT THAT NOTE AT \(index + 1)"
    }
    static let exact = "ECHOED EXACTLY"
    static let short = "KEEP GOING"
    static let listened = "PHRASE HEARD AGAIN"
    static let opened = "NEW MOVEMENT OPEN"
}
