@testable import Differator
import Testing

struct CombinedTests {
	@Test
	func identicalDocumentsProduceNoDiffs() {
		#expect(combined("a\nb\n", "a\nb\n") == [])
		#expect(combined("", "") == [])
	}

	@Test
	func diffsReconstructTheRightDocumentIncludingMoves() {
		let pairs: [(String, String)] = [
			("a\nb\nc\n", "a\nB\nc\n"),
			(
				"function a(){}\nfunction b(){}\nfunction c(){}\n",
				"function c(){}\nfunction a(){}\nfunction b(){}\n"
			),
			("foo\nbar\nbaz\n", "baz\nfoo\nqux\n"),
			("a\nb\nc\n", "x\ny\nc\n"),
			("func f() { x = 1; }\nfunc g() {}\n", "func g() {}\nfunc f() { x = 2; }\n"),
		]
		for (left, right) in pairs {
			#expect(reconstruct(left, right, combined(left, right)) == right)
		}
	}

	@Test
	func pureInsertionHasNoCharChangesAndIsNotMoved() {
		let diffs = combined("a\nc\n", "a\nb\nc\n")
		#expect(diffs.count == 1)
		let d = diffs[0]
		#expect(content("a\nc\n", d.deleted) == "")
		#expect(content("a\nb\nc\n", d.inserted) == "b\n")
		#expect(d.changes == nil)
		#expect(d.moved == nil)
	}

	@Test
	func pureDeletionHasNoCharChangesAndIsNotMoved() {
		let diffs = combined("a\nb\nc\n", "a\nc\n")
		#expect(diffs.count == 1)
		let d = diffs[0]
		#expect(content("a\nb\nc\n", d.deleted) == "b\n")
		#expect(content("a\nc\n", d.inserted) == "")
		#expect(d.changes == nil)
		#expect(d.moved == nil)
	}

	@Test
	func singleLineChangeProducesWordLevelChanges() {
		let diffs = combined("a\nb\nc\n", "a\nB\nc\n")
		#expect(diffs.count == 1)
		let d = diffs[0]
		#expect(content("a\nb\nc\n", d.deleted) == "b\n")
		#expect(content("a\nB\nc\n", d.inserted) == "B\n")
		#expect(d.changes == [
			change((index: 0, length: 1), (index: 0, length: 1)),
		])
		#expect(d.moved == nil)
	}

	@Test
	func wordChangeInsideLongerLine() {
		let diffs = combined("the quick brown fox\n", "the quick red fox\n")
		#expect(diffs.count == 1)
		let d = diffs[0]
		#expect(d.changes != nil)
		#expect(d.moved == nil)
	}

	@Test
	func multiLineChangesDoNotGetWordLevelDetail() {
		let diffs = combined("a\nb\nc\n", "x\ny\nc\n")
		#expect(diffs.allSatisfy { $0.changes == nil })
	}

	@Test
	func blockReplacedBySimilarLinesPairsEachLineAndCarriesWordChanges() {
		let left = "para 1\npara two\npara three\n"
		let right = "para x 1\npara y two\npara z three\n"
		let diffs = combined(left, right)
		#expect(diffs.count == 3)
		for d in diffs {
			#expect(d.changes != nil)
			#expect(d.moved != true)
		}
		#expect(content(left, diffs[0].deleted) == "para 1\n")
		#expect(content(right, diffs[0].inserted) == "para x 1\n")
		#expect(content(left, diffs[2].deleted) == "para three\n")
		#expect(content(right, diffs[2].inserted) == "para z three\n")
	}

	@Test
	func blockWithDissimilarLineKeepsThatPairAsPlainReplacement() {
		let diffs = combined("para 1\nzzz\n", "para x 1\nqqq\n")
		#expect(diffs.count == 2)
		#expect(diffs[0].changes != nil)
		#expect(diffs[1].changes == nil)
		#expect(content("para 1\nzzz\n", diffs[1].deleted) == "zzz\n")
		#expect(content("para x 1\nqqq\n", diffs[1].inserted) == "qqq\n")
	}

	@Test
	func blockOfDissimilarLinesIsNotSplitIntoWordLevelPairs() {
		let diffs = combined("one\ntwo\n", "three\nfour\n")
		#expect(diffs.count == 1)
		#expect(diffs[0].changes == nil)
	}

	@Test
	func exactMoveMarksMovedLinesOnBothSides() {
		let left = "function a(){}\nfunction b(){}\nfunction c(){}\n"
		let right = "function c(){}\nfunction a(){}\nfunction b(){}\n"
		let diffs = combined(left, right)
		let movedDels = diffs.filter { $0.moved == true && $0.deleted.length > 0 }
		let movedIns = diffs.filter { $0.moved == true && $0.inserted.length > 0 }
		#expect(movedDels.count == 1)
		#expect(movedIns.count == 1)
		#expect(content(left, movedDels[0].deleted) == "function c(){}\n")
		#expect(content(right, movedIns[0].inserted) == "function c(){}\n")
	}

	@Test
	func partiallyMovedBlockOnlyMarksMovedLines() {
		let left = "foo\nbar\nbaz\n"
		let right = "baz\nfoo\nqux\n"
		let diffs = combined(left, right)
		let movedDels = diffs.filter { $0.moved == true && $0.deleted.length > 0 }
		let movedIns = diffs.filter { $0.moved == true && $0.inserted.length > 0 }
		#expect(movedDels.count == 1)
		#expect(movedIns.count == 1)
		#expect(content(left, movedDels[0].deleted) == "baz\n")
		#expect(content(right, movedIns[0].inserted) == "baz\n")
		#expect(content(left, movedDels[0].deleted) != "bar\n")
	}

	@Test
	func editedMoveIsDetectedBySimilarity() {
		let left = "func f() { x = 1; }\nfunc g() {}\n"
		let right = "func g() {}\nfunc f() { x = 2; }\n"
		let diffs = combined(left, right)
		let moved = diffs.filter { $0.moved == true }
		#expect(moved.count == 2)
		let combined = content(left, moved[0].deleted) + content(left, moved[1].deleted)
		#expect(combined.contains("func f() { x = 1; }"))
	}

	@Test
	func lineReplacedByDissimilarLineIsNotAMove() {
		let diffs = combined("one\ntwo\n", "three\nfour\n")
		#expect(diffs.allSatisfy { $0.moved != true })
	}

	@Test
	func singleLineEditIsNotMisidentifiedAsAMove() {
		let left = "function f() { return true; }\n"
		let right = "function f() { return false; }\n"
		let diffs = combined(left, right)
		#expect(diffs.contains { $0.moved == true } == false)
		#expect(diffs[0].changes != nil)
	}
}
