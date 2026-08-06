@testable import Differator
import Testing

struct MyersTests {
	@Test
	func identicalDocumentsProduceNoDiffs() {
		#expect(myers("a\nb\nc\n", "a\nb\nc\n") == [])
		#expect(myers("", "") == [])
	}

	@Test
	func singleLineInsertion() {
		#expect(myers("a\nc\n", "a\nb\nc\n") == [diff(span(2, 0, 2, 0), span(2, 2, 2, 0))])
	}

	@Test
	func singleLineDeletion() {
		#expect(myers("a\nb\nc\n", "a\nc\n") == [diff(span(2, 2, 2, 0), span(2, 0, 2, 0))])
	}

	@Test
	func singleLineChange() {
		#expect(myers("a\nb\nc\n", "a\nB\nc\n") == [diff(span(2, 2, 2, 0), span(2, 2, 2, 0))])
	}

	@Test
	func replacementSpansMultipleLinesOnBothSides() {
		#expect(myers("a\nb\nc\nd\n", "a\nx\ny\nd\n") == [diff(span(2, 4, 2, 0), span(2, 4, 2, 0))])
	}

	@Test
	func firstLineChange() {
		#expect(myers("x\ny\n", "a\ny\n") == [diff(span(0, 2, 1, 0), span(0, 2, 1, 0))])
	}

	@Test
	func multipleSeparateChanges() {
		#expect(myers("a\nb\nc\n", "a\nB\nc\nd\n") == [
			diff(span(2, 2, 2, 0), span(2, 2, 2, 0)),
			diff(span(6, 0, 4, 0), span(6, 2, 4, 0)),
		])
	}

	@Test
	func emptyLeftDocument() {
		#expect(myers("", "x\n") == [diff(span(0, 0, 1, 0), span(0, 2, 1, 0))])
	}

	@Test
	func emptyRightDocument() {
		#expect(myers("x\n", "") == [diff(span(0, 2, 1, 0), span(0, 0, 1, 0))])
	}

	@Test
	func reorderingProducesDeletionThenInsertion() {
		#expect(myers("x\ny\n", "y\nx\n") == [
			diff(span(0, 2, 1, 0), span(0, 0, 1, 0)),
			diff(span(4, 0, 3, 0), span(2, 2, 2, 0)),
		])
	}

	@Test
	func noTrailingNewlineIsTreatedAsLineChange() {
		#expect(myers("a", "b") == [diff(span(0, 1, 1, 0), span(0, 1, 1, 0))])
	}

	@Test
	func appendingTrailingNewline() {
		#expect(myers("a", "a\n") == [diff(span(0, 1, 1, 0), span(0, 2, 1, 0))])
	}
}
