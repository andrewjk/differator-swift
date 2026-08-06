@testable import Differator
import Testing

struct CombinedRenderTextTests {
	@Test
	func rendersUnchangedDocumentsAsContext() {
		#expect(renderText("a\nb\n", "a\nb\n", combined("a\nb\n", "a\nb\n")) == " a\n b")
	}

	@Test
	func rendersPureInsertion() {
		#expect(renderText("a\nc\n", "a\nb\nc\n", combined("a\nc\n", "a\nb\nc\n")) == " a\n+b\n c")
	}

	@Test
	func rendersPureDeletion() {
		#expect(renderText("a\nb\nc\n", "a\nc\n", combined("a\nb\nc\n", "a\nc\n")) == " a\n-b\n c")
	}

	@Test
	func rendersWordLevelChangesInline() {
		#expect(renderText("a\nb\nc\n", "a\nB\nc\n", combined("a\nb\nc\n", "a\nB\nc\n")) == " a\n [-b-]{+B+}\n c")
	}

	@Test
	func rendersMultiLineReplacementWithoutWordDetail() {
		#expect(renderText("a\nb\nc\n", "x\ny\nc\n", combined("a\nb\nc\n", "x\ny\nc\n")) == "-a\n-b\n+x\n+y\n c")
	}

	@Test
	func rendersMovedLinesWithATilde() {
		let left = "function a(){}\nfunction b(){}\nfunction c(){}\n"
		let right = "function c(){}\nfunction a(){}\nfunction b(){}\n"
		#expect(renderText(left, right, combined(left, right)) == "~function c(){}\n function a(){}\n function b(){}\n~function c(){}")
	}

	@Test
	func rendersPartiallyMovedBlock() {
		let left = "foo\nbar\nbaz\n"
		let right = "baz\nfoo\nqux\n"
		#expect(renderText(left, right, combined(left, right)) == "~baz\n foo\n-bar\n~baz\n+qux")
	}

	@Test
	func consoleRendererColorsChangedWords() {
		let out = renderConsole("a\nb\nc\n", "a\nB\nc\n", combined("a\nb\nc\n", "a\nB\nc\n"))
		#expect(out == " a\n \u{1B}[31mb\u{1B}[0m\u{1B}[32mB\u{1B}[0m\n c")
	}

	@Test
	func consoleRendererColorsMovedLinesYellow() {
		let left = "function a(){}\nfunction b(){}\nfunction c(){}\n"
		let right = "function c(){}\nfunction a(){}\nfunction b(){}\n"
		let out = renderConsole(left, right, combined(left, right))
		#expect(out == "\u{1B}[33m~function c(){}\u{1B}[0m\n function a(){}\n function b(){}\n\u{1B}[33m~function c(){}\u{1B}[0m")
	}

	@Test
	func singleLineReplacedByMultipleLinesPairsFirstLineAsWordChange() {
		let left = "Headers\n\n---\n"
		let right = "Headers info\n\nhere is some text\n\n---\n"
		let out = renderText(left, right, combined(left, right))
		#expect(out == " Headers{+ info+}\n+\n+here is some text\n \n ---")
	}

	@Test
	func blockOfLinesReplacedBySimilarLinesShowsPerLineWordChanges() {
		let left = "para 1\npara two\npara three\n"
		let right = "para x 1\npara y two\npara z three\n"
		let out = renderText(left, right, combined(left, right))
		#expect(out == " para {+x +}1\n para {+y +}two\n para {+z +}three")
	}

	@Test
	func dissimilarLineInsideSimilarBlockRendersAsPlainReplacement() {
		let left = "para 1\nzzz\n"
		let right = "para x 1\nqqq\n"
		let out = renderText(left, right, combined(left, right))
		#expect(out == " para {+x +}1\n-zzz\n+qqq")
	}

	@Test
	func blockOfDissimilarLinesRendersWithoutWordDetail() {
		let left = "one\ntwo\n"
		let right = "three\nfour\n"
		let out = renderText(left, right, combined(left, right))
		#expect(out == "-one\n-two\n+three\n+four")
	}
}
