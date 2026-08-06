@testable import Differator
import Testing

struct MyersWordsTests {
	@Test
	func identicalLinesProduceNoChanges() {
		#expect(myersWords("", "") == [])
		#expect(myersWords("same", "same") == [])
	}

	@Test
	func wholeWordReplacement() {
		#expect(myersWords("brown", "red") == [
			change((index: 0, length: 5), (index: 0, length: 3)),
		])
	}

	@Test
	func wordChangeInsideSentenceChunksOnWordBoundaries() {
		#expect(myersWords("the quick brown fox", "the quick red fox") == [
			change((index: 10, length: 5), (index: 10, length: 3)),
		])
	}

	@Test
	func punctuationIsItsOwnChunk() {
		#expect(myersWords("foo.bar", "foo.baz") == [
			change((index: 4, length: 3), (index: 4, length: 3)),
		])
	}

	@Test
	func addedWordIsAnInsertion() {
		#expect(myersWords("foo bar", "foo baz bar") == [
			change((index: 4, length: 0), (index: 4, length: 4)),
		])
	}

	@Test
	func removedWordIsADeletion() {
		#expect(myersWords("foo bar baz", "foo baz") == [
			change((index: 4, length: 4), (index: 4, length: 0)),
		])
	}

	@Test
	func whitespaceChangeIsAChunkChange() {
		#expect(myersWords("a b", "a  b") == [
			change((index: 1, length: 1), (index: 1, length: 2)),
		])
	}
}
