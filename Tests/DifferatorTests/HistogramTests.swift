@testable import Differator
import Testing

struct HistogramTests {
	@Test
	func identicalDocumentsProduceNoDiffs() {
		#expect(histogram("a\nb\nc\n", "a\nb\nc\n") == [])
		#expect(histogram("", "") == [])
	}

	@Test
	func singleLineInsertion() {
		#expect(histogram("a\nc\n", "a\nb\nc\n") == [diff(span(2, 0, 2, 0), span(2, 2, 2, 0))])
	}

	@Test
	func singleLineDeletion() {
		#expect(histogram("a\nb\nc\n", "a\nc\n") == [diff(span(2, 2, 2, 0), span(2, 0, 2, 0))])
	}

	@Test
	func singleLineChange() {
		#expect(histogram("a\nb\nc\n", "a\nB\nc\n") == [diff(span(2, 2, 2, 0), span(2, 2, 2, 0))])
	}

	@Test
	func replacementSpansMultipleLinesOnBothSides() {
		#expect(histogram("a\nb\nc\nd\n", "a\nx\ny\nd\n") == [
			diff(span(2, 4, 2, 0), span(2, 4, 2, 0)),
		])
	}

	@Test
	func firstLineChange() {
		#expect(histogram("x\ny\n", "a\ny\n") == [diff(span(0, 2, 1, 0), span(0, 2, 1, 0))])
	}

	@Test
	func multipleSeparateChanges() {
		#expect(histogram("a\nb\nc\n", "a\nB\nc\nd\n") == [
			diff(span(2, 2, 2, 0), span(2, 2, 2, 0)),
			diff(span(6, 0, 4, 0), span(6, 2, 4, 0)),
		])
	}

	@Test
	func emptyLeftDocument() {
		#expect(histogram("", "x\n") == [diff(span(0, 0, 1, 0), span(0, 2, 1, 0))])
	}

	@Test
	func emptyRightDocument() {
		#expect(histogram("x\n", "") == [diff(span(0, 2, 1, 0), span(0, 0, 1, 0))])
	}

	@Test
	func reorderingProducesInsertionThenDeletion() {
		#expect(histogram("x\ny\n", "y\nx\n") == [
			diff(span(0, 0, 1, 0), span(0, 2, 1, 0)),
			diff(span(2, 2, 2, 0), span(4, 0, 3, 0)),
		])
	}

	@Test
	func noTrailingNewlineIsTreatedAsLineChange() {
		#expect(histogram("a", "b") == [diff(span(0, 1, 1, 0), span(0, 1, 1, 0))])
	}

	@Test
	func appendingTrailingNewline() {
		#expect(histogram("a", "a\n") == [diff(span(0, 1, 1, 0), span(0, 2, 1, 0))])
	}
}
