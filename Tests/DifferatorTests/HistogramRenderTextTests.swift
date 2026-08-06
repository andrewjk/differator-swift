@testable import Differator
import Testing

private func render(_ left: String, _ right: String) -> String {
	renderText(left, right, histogram(left, right))
}

struct HistogramRenderTextTests {
	@Test
	func identicalDocumentsPrintUnchangedLinesAsIs() {
		#expect(render("a\nb\nc\n", "a\nb\nc\n") == " a\n b\n c")
		#expect(render("", "") == "")
	}

	@Test
	func singleLineInsertion() {
		#expect(render("a\nc\n", "a\nb\nc\n") == " a\n+b\n c")
	}

	@Test
	func singleLineDeletion() {
		#expect(render("a\nb\nc\n", "a\nc\n") == " a\n-b\n c")
	}

	@Test
	func singleLineChange() {
		#expect(render("a\nb\nc\n", "a\nB\nc\n") == " a\n-b\n+B\n c")
	}

	@Test
	func replacementSpansMultipleLinesOnBothSides() {
		#expect(render("a\nb\nc\nd\n", "a\nx\ny\nd\n") == " a\n-b\n-c\n+x\n+y\n d")
	}

	@Test
	func multipleSeparateChanges() {
		#expect(render("a\nb\nc\n", "a\nB\nc\nd\n") == " a\n-b\n+B\n c\n+d")
	}

	@Test
	func emptyLeftDocument() {
		#expect(render("", "x\n") == "+x")
	}

	@Test
	func emptyRightDocument() {
		#expect(render("x\n", "") == "-x")
	}

	@Test
	func reorderingProducesInsertionThenDeletion() {
		#expect(render("x\ny\n", "y\nx\n") == "+y\n x\n-y")
	}

	@Test
	func beforeVsAfterRendersAValidDiff() throws {
		let before = try FixtureLoader.load("before")
		let after = try FixtureLoader.load("after")
		let out = renderText(before, after, histogram(before, after))

		#expect(out.contains("-  public int add (int a, int b)"))
		#expect(out.contains("+  public int mul (int a, int b)"))

		let beforeSet = Set(before.split(separator: "\n", omittingEmptySubsequences: false).map(String.init))
		let afterSet = Set(after.split(separator: "\n", omittingEmptySubsequences: false).map(String.init))

		for line in out.split(separator: "\n", omittingEmptySubsequences: false) {
			let body = String(line.dropFirst())
			if line.hasPrefix("-") {
				#expect(beforeSet.contains(body))
			} else if line.hasPrefix("+") {
				#expect(afterSet.contains(body))
			} else {
				#expect(beforeSet.contains(body))
				#expect(afterSet.contains(body))
			}
		}
	}
}
