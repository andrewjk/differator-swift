@testable import Differator
import Testing

struct MyersCharTests {
	@Test
	func identicalStringsProduceNoChanges() {
		#expect(myersChar("", "") == [])
		#expect(myersChar("same", "same") == [])
	}

	@Test
	func singleCharacterReplacement() {
		#expect(myersChar("x", "y") == [
			change((index: 0, length: 1), (index: 0, length: 1)),
		])
	}

	@Test
	func fullWordReplacement() {
		#expect(myersChar("old", "new") == [
			change((index: 0, length: 3), (index: 0, length: 3)),
		])
	}

	@Test
	func trailingInsertion() {
		#expect(myersChar("foo", "foobar") == [
			change((index: 3, length: 0), (index: 3, length: 3)),
		])
	}

	@Test
	func trailingDeletion() {
		#expect(myersChar("foobar", "foo") == [
			change((index: 3, length: 3), (index: 3, length: 0)),
		])
	}

	@Test
	func middleInsertion() {
		#expect(myersChar("cat", "cart") == [
			change((index: 2, length: 0), (index: 2, length: 1)),
		])
	}

	@Test
	func insertIntoEmptyString() {
		#expect(myersChar("", "x") == [
			change((index: 0, length: 0), (index: 0, length: 1)),
		])
	}

	@Test
	func deleteEverything() {
		#expect(myersChar("a", "") == [
			change((index: 0, length: 1), (index: 0, length: 0)),
		])
	}

	@Test
	func deleteOneOfRepeatedCharacters() {
		#expect(myersChar("aaa", "aa") == [
			change((index: 2, length: 1), (index: 2, length: 0)),
		])
	}

	@Test
	func reorderedCharactersProduceSeparateChanges() {
		#expect(myersChar("ab", "ba") == [
			change((index: 0, length: 1), (index: 0, length: 0)),
			change((index: 2, length: 0), (index: 1, length: 1)),
		])
	}

	@Test
	func multipleChangesWithinALine() {
		#expect(myersChar("hello world", "hello there") == [
			change((index: 6, length: 2), (index: 6, length: 3)),
			change((index: 9, length: 2), (index: 10, length: 1)),
		])
	}
}
