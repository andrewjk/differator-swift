import Foundation

/// A line within a source string, including its trailing newline (if any).
/// `start` is a character offset into the source string and `length` is the
/// number of characters in the line, newline included.
struct Line {
	let text: Substring
	let start: Int
	let length: Int
}

/// A primitive edit operation produced by a line-level diff algorithm.
enum Op {
	case equal(line: Int)
	case delete(line: Int)
	case insert(line: Int)
}

/// Splits `text` into lines, preserving trailing newlines.
///
/// Mirrors `splitLines` in the TypeScript implementation: each returned line
/// includes its terminating `"\n"` when present, and a final line without a
/// newline is still emitted.
func splitLines(_ text: String) -> [Line] {
	var lines: [Line] = []
	lines.reserveCapacity(text.count / 32 + 1)

	let end = text.endIndex
	var lineStartIdx = text.startIndex
	var lineStartOffset = 0
	var offset = 0
	var i = text.startIndex

	while i < end {
		let next = text.index(after: i)
		if text[i] == "\n" {
			let length = offset - lineStartOffset + 1
			lines.append(
				Line(
					text: text[lineStartIdx ..< next],
					start: lineStartOffset,
					length: length
				)
			)
			lineStartIdx = next
			lineStartOffset = offset + 1
		}
		offset += 1
		i = next
	}

	if lineStartIdx < end {
		let length = offset - lineStartOffset
		lines.append(
			Line(
				text: text[lineStartIdx ..< end],
				start: lineStartOffset,
				length: length
			)
		)
	}

	return lines
}

/// Converts a flat list of edit operations into coalesced `Diff` entries.
///
/// Consecutive deletes and inserts are merged into a single `Diff`; an
/// `equal` op flushes any pending run.
func toDiffs(
	ops: [Op],
	a: [Line],
	b: [Line],
	aLen: Int,
	bLen: Int
) -> [Diff] {
	var diffs: [Diff] = []
	var delStart = -1
	var insStart = -1
	var aPos = 0
	var bPos = 0

	func flush() {
		let leftStart = delStart == -1 ? aPos : delStart
		let rightStart = insStart == -1 ? bPos : insStart
		if leftStart == aPos, rightStart == bPos {
			return
		}
		diffs.append(
			Diff(
				deleted: span(a, leftStart, aPos, aLen),
				inserted: span(b, rightStart, bPos, bLen)
			)
		)
		delStart = -1
		insStart = -1
	}

	for op in ops {
		switch op {
		case .equal:
			flush()
			aPos += 1
			bPos += 1
		case .delete:
			if delStart == -1 {
				delStart = aPos
			}
			aPos += 1
		case .insert:
			if insStart == -1 {
				insStart = bPos
			}
			bPos += 1
		}
	}
	flush()
	return diffs
}

@inline(__always)
private func span(_ lines: [Line], _ start: Int, _ end: Int, _ textLen: Int) -> Span {
	let index = start < lines.count ? lines[start].start : textLen
	let stop = end < lines.count ? lines[end].start : textLen
	return Span(index: index, length: stop - index, line: start + 1, column: 0)
}
