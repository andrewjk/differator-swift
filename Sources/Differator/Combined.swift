import Foundation

/// Similarity threshold above which two lines are considered moved rather
/// than independently edited.
private let moveSimilarity: Double = 0.5

/// Lines longer than this are not character-diffed inline; they are emitted
/// as plain replacements to keep memory and runtime bounded.
private let maxCharDiffLine = 4096

/// A line-level building block produced while classifying moves.
private final class LineUnit {
	enum Side {
		case del
		case ins
	}

	let side: Side
	let text: Substring
	let index: Int
	let length: Int
	let line: Int
	let diffIndex: Int
	var moved = false

	init(side: Side, snippet: LineSnippet, diffIndex: Int) {
		self.side = side
		text = snippet.text
		index = snippet.index
		length = snippet.length
		line = snippet.line
		self.diffIndex = diffIndex
	}
}

/// A line slice produced when expanding a `Span` into its individual lines.
private struct LineSnippet {
	let text: Substring
	let index: Int
	let length: Int
	let line: Int
}

/// Diffs two strings using the histogram algorithm, then post-processes the
/// result to detect moved blocks and emit word-level changes for simple
/// single-line replacements.
public func combined(_ left: String, _ right: String) -> [Diff] {
	let diffs = histogram(left, right)
	let units = collectUnits(left: left, right: right, diffs: diffs)
	detectMoves(units: units)
	return reemit(left: left, right: right, diffs: diffs, units: units)
}

private func collectUnits(left: String, right: String, diffs: [Diff]) -> [LineUnit] {
	var units: [LineUnit] = []
	for (diffIndex, d) in diffs.enumerated() {
		for snippet in expandSpan(left, d.deleted) {
			units.append(LineUnit(side: .del, snippet: snippet, diffIndex: diffIndex))
		}
		for snippet in expandSpan(right, d.inserted) {
			units.append(LineUnit(side: .ins, snippet: snippet, diffIndex: diffIndex))
		}
	}
	return units
}

private func expandSpan(_ text: String, _ span: Span) -> [LineSnippet] {
	let sliceStart = text.index(text.startIndex, offsetBy: span.index)
	let sliceEnd = text.index(sliceStart, offsetBy: span.length)
	let slice = text[sliceStart ..< sliceEnd]

	var out: [LineSnippet] = []
	var lineStartIdx = slice.startIndex
	var lineStartOffset = 0
	var line = span.line
	var offset = 0
	var i = slice.startIndex

	while i < slice.endIndex {
		let next = slice.index(after: i)
		if slice[i] == "\n" {
			let length = offset - lineStartOffset + 1
			out.append(
				LineSnippet(
					text: slice[lineStartIdx ..< next],
					index: span.index + lineStartOffset,
					length: length,
					line: line
				)
			)
			line += 1
			lineStartIdx = next
			lineStartOffset = offset + 1
		}
		offset += 1
		i = next
	}

	if lineStartIdx < slice.endIndex {
		let length = offset - lineStartOffset
		out.append(
			LineSnippet(
				text: slice[lineStartIdx ..< slice.endIndex],
				index: span.index + lineStartOffset,
				length: length,
				line: line
			)
		)
	}

	return out
}

private func detectMoves(units: [LineUnit]) {
	let dels = units.filter { $0.side == .del }
	let ins = units.filter { $0.side == .ins }

	var byContent: [String: [LineUnit]] = [:]
	for u in dels {
		let key = String(normalize(u.text))
		byContent[key, default: []].append(u)
	}

	for u in ins {
		let key = String(normalize(u.text))
		guard var list = byContent[key] else { continue }
		var matched: LineUnit?
		var i = list.count - 1
		while i >= 0 {
			let candidate = list[i]
			if candidate.diffIndex != u.diffIndex {
				list.remove(at: i)
				matched = candidate
				break
			}
			i -= 1
		}
		if let match = matched {
			match.moved = true
			u.moved = true
			if list.isEmpty {
				byContent.removeValue(forKey: key)
			} else {
				byContent[key] = list
			}
		}
	}

	let unmatchedDel = dels.filter { !$0.moved }
	let unmatchedIns = ins.filter { !$0.moved }
	var di = 0
	var ii = 0
	while di < unmatchedDel.count, ii < unmatchedIns.count {
		let d = unmatchedDel[di]
		let i = unmatchedIns[ii]
		if d.diffIndex != i.diffIndex,
		   lineSimilarity(normalize(d.text), normalize(i.text)) >= moveSimilarity
		{
			d.moved = true
			i.moved = true
		}
		di += 1
		ii += 1
	}
}

private func reemit(left _: String, right _: String, diffs: [Diff], units: [LineUnit]) -> [Diff] {
	var byDiff: [Int: (dels: [LineUnit], ins: [LineUnit])] = [:]
	for u in units {
		var entry = byDiff[u.diffIndex] ?? ([], [])
		switch u.side {
		case .del: entry.dels.append(u)
		case .ins: entry.ins.append(u)
		}
		byDiff[u.diffIndex] = entry
	}

	var result: [Diff] = []
	result.reserveCapacity(diffs.count)

	for (diffIndex, d) in diffs.enumerated() {
		let entry = byDiff[diffIndex] ?? ([], [])
		let dels = entry.dels
		let ins = entry.ins
		let hasMoved = dels.contains { $0.moved } || ins.contains { $0.moved }

		if !hasMoved {
			if let paired = pairedChange(dels, ins, d) {
				result.append(contentsOf: paired)
				continue
			}
			result.append(d)
			continue
		}

		for run in groupByMoved(dels) {
			result.append(
				Diff(
					deleted: spanOfRun(run),
					inserted: Span(
						index: d.inserted.index,
						length: 0,
						line: d.inserted.line,
						column: 0
					),
					moved: run[0].moved
				)
			)
		}
		for run in groupByMoved(ins) {
			result.append(
				Diff(
					deleted: Span(
						index: d.deleted.index + d.deleted.length,
						length: 0,
						line: d.deleted.line,
						column: 0
					),
					inserted: spanOfRun(run),
					moved: run[0].moved
				)
			)
		}
	}

	return result
}

private func groupByMoved(_ units: [LineUnit]) -> [[LineUnit]] {
	var groups: [[LineUnit]] = []
	for u in units {
		if let last = groups.last, last[0].moved == u.moved {
			groups[groups.count - 1].append(u)
		} else {
			groups.append([u])
		}
	}
	return groups
}

@inline(__always)
private func spanOfRun(_ run: [LineUnit]) -> Span {
	let first = run[0]
	let last = run[run.count - 1]
	return Span(
		index: first.index,
		length: last.index + last.length - first.index,
		line: first.line,
		column: 0
	)
}

/// Builds a word-level paired change from a deleted line and an inserted line,
/// or `nil` if the lines aren't suitable for word-level diffing.
private func wordChange(_ a: LineUnit, _ b: LineUnit) -> [CharChange]? {
	let da = normalize(a.text)
	let db = normalize(b.text)
	guard da != db,
	      da.count <= maxCharDiffLine,
	      db.count <= maxCharDiffLine
	else { return nil }
	let changes = myersWords(da, db)
	return changes.isEmpty ? nil : changes
}

/// Returns the span of a single line unit.
@inline(__always)
private func spanOfLine(_ u: LineUnit) -> Span {
	Span(index: u.index, length: u.length, line: u.line, column: 0)
}

/// Emits word-level changed lines for replaced blocks: a single deleted line
/// replaced by one or more inserted lines (pairing with the first), or a block
/// of N deleted lines replaced by N inserted lines (pairing line by line).
/// Returns `nil` when no word-level pairing applies.
private func pairedChange(
	_ dels: [LineUnit], _ ins: [LineUnit], _ d: Diff
) -> [Diff]? {
	// 1:1 single-line replacement.
	if dels.count == 1, ins.count == 1 {
		guard let changes = wordChange(dels[0], ins[0]) else { return nil }
		return [
			Diff(
				deleted: d.deleted,
				inserted: d.inserted,
				changes: changes
			),
		]
	}

	// One deleted line replaced by several inserted lines: pair the deleted
	// line with the first inserted line, then emit the remaining inserted
	// lines as pure insertions.
	if dels.count == 1, ins.count > 1 {
		guard let changes = wordChange(dels[0], ins[0]) else { return nil }
		var out: [Diff] = [
			Diff(
				deleted: spanOfLine(dels[0]),
				inserted: spanOfLine(ins[0]),
				changes: changes
			),
		]
		for unit in ins.dropFirst() {
			out.append(
				Diff(
					deleted: Span(
						index: d.deleted.index + d.deleted.length,
						length: 0,
						line: d.deleted.line,
						column: 0
					),
					inserted: spanOfLine(unit)
				)
			)
		}
		return out
	}

	// A block of N deleted lines replaced by N inserted lines: pair each
	// deleted line with the inserted line at the same offset. Similar pairs
	// become word-level changes, dissimilar pairs stay as plain replacement
	// lines, and identical lines are dropped entirely.
	if dels.count == ins.count, dels.count > 1 {
		var out: [Diff] = []
		var hasInline = false
		for i in 0 ..< dels.count {
			let del = dels[i]
			let line = ins[i]
			let da = normalize(del.text)
			let db = normalize(line.text)
			if da == db {
				continue
			}
			let changes: [CharChange]?
			if lineSimilarity(da, db) >= moveSimilarity {
				changes = wordChange(del, line)
			} else {
				changes = nil
			}
			out.append(
				Diff(
					deleted: spanOfLine(del),
					inserted: spanOfLine(line),
					changes: changes
				)
			)
			if changes != nil {
				hasInline = true
			}
		}
		if hasInline {
			return out
		}
	}

	return nil
}

@inline(__always)
private func normalize(_ text: Substring) -> Substring {
	text.hasSuffix("\n") ? text.dropLast() : text
}

private func lineSimilarity(_ a: Substring, _ b: Substring) -> Double {
	if a == b {
		return 1
	}
	if a.isEmpty || b.isEmpty {
		return 0
	}

	var count: [Character: Int] = [:]
	count.reserveCapacity(max(a.count, b.count))
	for ch in a {
		count[ch, default: 0] += 1
	}

	var common = 0
	for ch in b {
		if let c = count[ch], c > 0 {
			common += 1
			count[ch] = c - 1
		}
	}

	return Double(2 * common) / Double(a.count + b.count)
}
