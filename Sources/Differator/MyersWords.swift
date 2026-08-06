import Foundation

/// A lexical token produced by `tokenize`.
private struct Token {
	let text: Substring
	let index: Int
	let length: Int
}

/// Diffs two strings token-by-token, where tokens are runs of word
/// characters or non-word characters, and returns coalesced character-range
/// changes spanning whole tokens.
public func myersWords(_ a: some StringProtocol, _ b: some StringProtocol) -> [CharChange] {
	let aSub = Substring(a)
	let bSub = Substring(b)
	let ta = tokenize(aSub)
	let tb = tokenize(bSub)
	let ops = diffArrays(ta.map(\.text), tb.map(\.text))

	var changes: [CharChange] = []
	var aTok = 0
	var bTok = 0
	var delStart = -1
	var insStart = -1

	@inline(__always)
	func deletedRange() -> CharChange.Range {
		if delStart == -1 {
			let index = aTok < ta.count ? ta[aTok].index : aSub.count
			return CharChange.Range(index: index, length: 0)
		}
		let firstToken = ta[delStart]
		let lastToken = ta[aTok - 1]
		return CharChange.Range(
			index: firstToken.index,
			length: (lastToken.index + lastToken.length) - firstToken.index
		)
	}

	@inline(__always)
	func insertedRange() -> CharChange.Range {
		if insStart == -1 {
			let index = bTok < tb.count ? tb[bTok].index : bSub.count
			return CharChange.Range(index: index, length: 0)
		}
		let firstToken = tb[insStart]
		let lastToken = tb[bTok - 1]
		return CharChange.Range(
			index: firstToken.index,
			length: (lastToken.index + lastToken.length) - firstToken.index
		)
	}

	func flush() {
		if delStart == -1, insStart == -1 {
			return
		}
		changes.append(
			CharChange(deleted: deletedRange(), inserted: insertedRange())
		)
		delStart = -1
		insStart = -1
	}

	for op in ops {
		switch op {
		case .equal:
			flush()
			aTok += 1
			bTok += 1
		case .delete:
			if delStart == -1 {
				delStart = aTok
			}
			aTok += 1
		case .insert:
			if insStart == -1 {
				insStart = bTok
			}
			bTok += 1
		}
	}
	flush()
	return changes
}

private func tokenize(_ text: Substring) -> [Token] {
	if text.isEmpty {
		return []
	}

	var charIndices: [String.Index] = []
	charIndices.reserveCapacity(text.count)
	var idx = text.startIndex
	while idx < text.endIndex {
		charIndices.append(idx)
		idx = text.index(after: idx)
	}
	let count = charIndices.count

	var tokens: [Token] = []
	var start = 0
	var prevWord = isWordChar(text[charIndices[0]])

	for i in 1 ..< count {
		let word = isWordChar(text[charIndices[i]])
		if word != prevWord {
			tokens.append(
				Token(
					text: text[charIndices[start] ..< charIndices[i]],
					index: start,
					length: i - start
				)
			)
			start = i
			prevWord = word
		}
	}

	tokens.append(
		Token(
			text: text[charIndices[start] ..< text.endIndex],
			index: start,
			length: count - start
		)
	)
	return tokens
}

@inline(__always)
private func isWordChar(_ c: Character) -> Bool {
	guard let scalar = c.asciiValue else { return false }
	return (scalar >= 0x41 && scalar <= 0x5A) // A-Z
		|| (scalar >= 0x61 && scalar <= 0x7A) // a-z
		|| (scalar >= 0x30 && scalar <= 0x39) // 0-9
		|| scalar == 0x5F // _
}
