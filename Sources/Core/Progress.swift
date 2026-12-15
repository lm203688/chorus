import Foundation

@MainActor
final class ChorusProgress: ObservableObject {
    @Published var bestScore: Int { didSet { defaults.set(bestScore, forKey: Keys.score) } }
    @Published var runs: Int { didSet { defaults.set(runs, forKey: Keys.runs) } }
    @Published var codas: Int { didSet { defaults.set(codas, forKey: Keys.codas) } }

    private let defaults: UserDefaults
    private enum Keys {
        static let score = "ch.bestScore"
        static let runs = "ch.runs"
        static let codas = "ch.codas"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.bestScore = defaults.integer(forKey: Keys.score)
        self.runs = defaults.integer(forKey: Keys.runs)
        self.codas = defaults.integer(forKey: Keys.codas)
    }

    func record(score: Int, coda: Bool) {
        runs += 1
        if score > bestScore { bestScore = score }
        if coda { codas += 1 }
    }
}
