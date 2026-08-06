@testable import Differator
import Testing

private let red = "\u{1B}[31m"
private let green = "\u{1B}[32m"
private let reset = "\u{1B}[0m"

@inline(__always)
private func red(_ s: String) -> String {
	red + s + reset
}

@inline(__always)
private func green(_ s: String) -> String {
	green + s + reset
}

struct RenderConsoleTests {
	@Test
	func identicalDocumentsPrintUnchangedLinesAsIs() {
		#expect(renderConsole("a\nb\nc\n", "a\nb\nc\n", []) == " a\n b\n c")
		#expect(renderConsole("", "", []) == "")
	}

	@Test
	func singleLineInsertion() {
		#expect(renderConsole("a\nc\n", "a\nb\nc\n", [diff(span(2, 0, 2, 0), span(2, 2, 2, 0))]) == " a\n\(green("+b"))\n c")
	}

	@Test
	func singleLineDeletion() {
		#expect(renderConsole("a\nb\nc\n", "a\nc\n", [diff(span(2, 2, 2, 0), span(2, 0, 2, 0))]) == " a\n\(red("-b"))\n c")
	}

	@Test
	func singleLineChange() {
		#expect(renderConsole("a\nb\nc\n", "a\nB\nc\n", [diff(span(2, 2, 2, 0), span(2, 2, 2, 0))]) == " a\n\(red("-b"))\n\(green("+B"))\n c")
	}

	@Test
	func replacementSpansMultipleLinesOnBothSides() {
		#expect(renderConsole("a\nb\nc\nd\n", "a\nx\ny\nd\n", [diff(span(2, 4, 2, 0), span(2, 4, 2, 0))]) == " a\n\(red("-b"))\n\(red("-c"))\n\(green("+x"))\n\(green("+y"))\n d")
	}

	@Test
	func multipleSeparateChanges() {
		#expect(renderConsole("a\nb\nc\n", "a\nB\nc\nd\n", [
			diff(span(2, 2, 2, 0), span(2, 2, 2, 0)),
			diff(span(6, 0, 4, 0), span(6, 2, 4, 0)),
		]) == " a\n\(red("-b"))\n\(green("+B"))\n c\n\(green("+d"))")
	}

	@Test
	func emptyLeftDocument() {
		#expect(renderConsole("", "x\n", [diff(span(0, 0, 1, 0), span(0, 2, 1, 0))]) == green("+x"))
	}

	@Test
	func emptyRightDocument() {
		#expect(renderConsole("x\n", "", [diff(span(0, 2, 1, 0), span(0, 0, 1, 0))]) == red("-x"))
	}

	@Test
	func reorderingProducesDeletionThenInsertion() {
		#expect(renderConsole("x\ny\n", "y\nx\n", [
			diff(span(0, 2, 1, 0), span(0, 0, 1, 0)),
			diff(span(4, 0, 3, 0), span(2, 2, 2, 0)),
		]) == "\(red("-x"))\n y\n\(green("+x"))")
	}
}
