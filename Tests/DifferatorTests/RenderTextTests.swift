@testable import Differator
import Testing

struct RenderTextTests {
	@Test
	func identicalDocumentsPrintUnchangedLinesAsIs() {
		#expect(renderText("a\nb\nc\n", "a\nb\nc\n", []) == " a\n b\n c")
		#expect(renderText("", "", []) == "")
	}

	@Test
	func singleLineInsertion() {
		#expect(renderText("a\nc\n", "a\nb\nc\n", [diff(span(2, 0, 2, 0), span(2, 2, 2, 0))]) == " a\n+b\n c")
	}

	@Test
	func singleLineDeletion() {
		#expect(renderText("a\nb\nc\n", "a\nc\n", [diff(span(2, 2, 2, 0), span(2, 0, 2, 0))]) == " a\n-b\n c")
	}

	@Test
	func singleLineChange() {
		#expect(renderText("a\nb\nc\n", "a\nB\nc\n", [diff(span(2, 2, 2, 0), span(2, 2, 2, 0))]) == " a\n-b\n+B\n c")
	}

	@Test
	func replacementSpansMultipleLinesOnBothSides() {
		#expect(renderText("a\nb\nc\nd\n", "a\nx\ny\nd\n", [diff(span(2, 4, 2, 0), span(2, 4, 2, 0))]) == " a\n-b\n-c\n+x\n+y\n d")
	}

	@Test
	func multipleSeparateChanges() {
		#expect(renderText("a\nb\nc\n", "a\nB\nc\nd\n", [
			diff(span(2, 2, 2, 0), span(2, 2, 2, 0)),
			diff(span(6, 0, 4, 0), span(6, 2, 4, 0)),
		]) == " a\n-b\n+B\n c\n+d")
	}

	@Test
	func emptyLeftDocument() {
		#expect(renderText("", "x\n", [diff(span(0, 0, 1, 0), span(0, 2, 1, 0))]) == "+x")
	}

	@Test
	func emptyRightDocument() {
		#expect(renderText("x\n", "", [diff(span(0, 2, 1, 0), span(0, 0, 1, 0))]) == "-x")
	}

	@Test
	func reorderingProducesDeletionThenInsertion() {
		#expect(renderText("x\ny\n", "y\nx\n", [
			diff(span(0, 2, 1, 0), span(0, 0, 1, 0)),
			diff(span(4, 0, 3, 0), span(2, 2, 2, 0)),
		]) == "-x\n y\n+x")
	}
}
