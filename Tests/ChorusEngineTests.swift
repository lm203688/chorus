import XCTest
@testable import Chorus

@MainActor
final class ChorusEngineTests: XCTestCase {

    private func game(chapter: Int = 0, breaths: Int = ChorusRules.breaths,
                      input: [Note] = [], cleared: Int = 0) -> ChorusGame {
        ChorusGame(chapterIndex: chapter, breaths: breaths, input: input, cleared: cleared)
    }

    func testEightMovementsWithGrowingPhrases() {
        let chapters = ChorusGame.standardChapters
        XCTAssertEqual(chapters.count, ChorusRules.chapters)
        XCTAssertEqual(chapters.first?.length, 4)
        XCTAssertEqual(chapters.last?.length, 10)
        for (a, b) in zip(chapters, chapters.dropFirst()) {
            XCTAssertLessThanOrEqual(a.length, b.length)
        }
    }

    func testMotifsTransposeFromTheirKey() {
        let chapters = ChorusGame.standardChapters
        for chapter in chapters {
            XCTAssertEqual(chapter.motif.count, chapter.length)
            XCTAssertEqual(chapter.motif.first, chapter.key)
            XCTAssertTrue(chapter.motif.allSatisfy { $0 >= .c })
        }
    }

    func testStartStateIsARoundWithAFullBreath() {
        let g = game()
        XCTAssertEqual(g.chapterIndex, 0)
        XCTAssertEqual(g.breaths, ChorusRules.breaths)
        XCTAssertEqual(g.phase, .round)
        XCTAssertEqual(g.verdict, .unfinished)
        XCTAssertFalse(g.runEnded)
    }

    func testExactEchoOpensTheNextMovement() {
        let g = game()
        let motif = g.chapter.motif
        for note in motif { g.tap(note) }
        XCTAssertEqual(g.cleared, 1)
        XCTAssertEqual(g.chapterIndex, 1)
        XCTAssertEqual(g.input, [])
        XCTAssertNil(g.wrongIndex)
    }

    func testWrongEchoCostsABreathAndPointsAtTheNote() {
        let g = game()
        let motif = g.chapter.motif
        var wrong = motif
        wrong[1] = motif[1] == .c ? .g : .c
        for note in wrong { g.tap(note) }
        XCTAssertEqual(g.breaths, ChorusRules.breaths - 1)
        XCTAssertEqual(g.wrongIndex, 1)
        XCTAssertEqual(g.cleared, 0)
        XCTAssertEqual(g.input, [])
    }

    func testZeroBreathEndsThePerformance() {
        let g = game(breaths: 1)
        let motif = g.chapter.motif
        var wrong = motif
        wrong[0] = motif[0] == .d ? .a : .d
        for note in wrong { g.tap(note) }
        XCTAssertEqual(g.breaths, 0)
        XCTAssertTrue(g.runEnded)
        XCTAssertEqual(g.verdict, .lost)
    }

    func testCleanEchoGivesABreathBackButNotBeyondTheCap() {
        let g = game(breaths: ChorusRules.breaths - 1)
        for note in g.chapter.motif { g.tap(note) }
        XCTAssertEqual(g.breaths, ChorusRules.breaths)
    }

    func testLastMovementEndsInCoda() {
        let g = game(chapter: ChorusRules.chapters - 1, cleared: ChorusRules.chapters - 1)
        for note in g.chapter.motif { g.tap(note) }
        XCTAssertTrue(g.runEnded)
        XCTAssertEqual(g.verdict, .coda)
        XCTAssertEqual(g.cleared, ChorusRules.chapters)
    }

    func testInputCannotExceedPhraseLength() {
        let g = game()
        for _ in 0..<6 { g.tap(.c) }
        XCTAssertLessThanOrEqual(g.input.count, g.chapter.length)
    }

    func testListenRevealsWithoutCostingABreath() {
        let g = game(breaths: 3)
        g.listen()
        XCTAssertTrue(g.revealing)
        XCTAssertEqual(g.breaths, 3)
        g.stopListening()
        XCTAssertFalse(g.revealing)
    }

    func testTappingHidesTheReveal() {
        let g = game()
        g.listen()
        XCTAssertTrue(g.revealing)
        g.tap(g.chapter.motif[0])
        XCTAssertFalse(g.revealing)
    }

    func testClearInputKeepsBreaths() {
        let g = game(input: [.c, .d])
        g.clearInput()
        XCTAssertEqual(g.input, [])
        XCTAssertEqual(g.breaths, ChorusRules.breaths)
    }

    func testAbandonFilesThePerformance() {
        let g = game(chapter: 4, cleared: 4)
        g.abandon()
        XCTAssertTrue(g.runEnded)
        XCTAssertEqual(g.verdict, .lost)
    }

    func testScoreCountsMovementsAndBreath() {
        let g = game(chapter: 3, breaths: 2, cleared: 3)
        XCTAssertEqual(g.score, 3 * ChorusRules.scorePerChapter + 2 * ChorusRules.scorePerBreath)
    }

    func testScoreNeverNegative() {
        let g = game(breaths: 0, cleared: 0)
        XCTAssertGreaterThanOrEqual(g.score, 0)
    }

    func testRemainingCountsSlots() {
        let g = game(input: [.c, .d])
        XCTAssertEqual(g.remaining, g.chapter.length - 2)
        XCTAssertEqual(g.noteLabel(at: 0), "C")
        XCTAssertEqual(g.noteLabel(at: 2), "?")
    }

    func testPreviewFixtures() {
        XCTAssertEqual(ChorusGame.previewRound().chapterIndex, 3)
        XCTAssertTrue(ChorusGame.previewReport().runEnded)
        XCTAssertEqual(ChorusGame.previewCoda().verdict, .coda)
    }

    func testNoteWrapping() {
        XCTAssertEqual(Note.c.raised(1), .d)
        XCTAssertEqual(Note.b.raised(1), .c)
        XCTAssertEqual(Note.c.raised(7), .c)
        XCTAssertEqual(Note.c.raised(-1), .b)
    }
}
