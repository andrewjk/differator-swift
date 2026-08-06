import Foundation

/// Renders a list of diffs as plain text with ` `, `-`, `+`, and `~` markers.
///
/// Unchanged lines are prefixed with a space; deleted lines with `-` (or `~`
/// if the line is moved); inserted lines with `+` (or `~` if moved).
/// Single-line replacements that carry word-level changes are rendered
/// inline using `[-...-]` and `{+...+}` markers.
public func renderText(_ left: String, _ right: String, _ diffs: [Diff]) -> String {
	let leftLines = sliceLines(Substring(left))
	var out: [String] = []
	out.reserveCapacity(leftLines.count + diffs.count)
	var i = 0

	for diff in diffs {
		let delStart = diff.deleted.line - 1
		while i < delStart {
			out.append(" " + leftLines[i])
			i += 1
		}

		let deleted = linesOf(left, diff.deleted)
		let inserted = linesOf(right, diff.inserted)

		if let changes = diff.changes, deleted.count == 1, inserted.count == 1 {
			out.append(" " + renderWord(deleted[0], inserted[0], changes))
			i += 1
			continue
		}

		let moved = diff.moved == true
		let delMark = moved ? "~" : "-"
		let insMark = moved ? "~" : "+"
		for line in deleted {
			out.append(delMark + line)
		}
		for line in inserted {
			out.append(insMark + line)
		}
		i += deleted.count
	}

	while i < leftLines.count {
		out.append(" " + leftLines[i])
		i += 1
	}

	return out.joined(separator: "\n")
}

@inline(__always)
private func renderWord(_ del: Substring, _ ins: Substring, _ changes: [CharChange]) -> String {
	var out = ""
	var dp = 0

	for c in changes {
		let dpIdx = del.index(del.startIndex, offsetBy: dp)
		let delStartIdx = del.index(del.startIndex, offsetBy: c.deleted.index)
		out += del[dpIdx ..< delStartIdx]
		if c.deleted.length > 0 {
			let delEndIdx = del.index(delStartIdx, offsetBy: c.deleted.length)
			out += "[-"
			out += del[delStartIdx ..< delEndIdx]
			out += "-]"
		}
		if c.inserted.length > 0 {
			let insStartIdx = ins.index(ins.startIndex, offsetBy: c.inserted.index)
			let insEndIdx = ins.index(insStartIdx, offsetBy: c.inserted.length)
			out += "{+"
			out += ins[insStartIdx ..< insEndIdx]
			out += "+}"
		}
		dp = c.deleted.index + c.deleted.length
	}

	let dpIdx = del.index(del.startIndex, offsetBy: dp)
	out += del[dpIdx...]
	return out
}

/// Splits text by `"\n"`, dropping a trailing empty entry caused by a final
/// newline. Empty input returns an empty list.
private func sliceLines(_ text: Substring) -> [Substring] {
	if text.isEmpty {
		return []
	}

	var lines: [Substring] = []
	lines.reserveCapacity(text.count / 32 + 1)

	var startIdx = text.startIndex
	var i = text.startIndex

	while i < text.endIndex {
		let next = text.index(after: i)
		if text[i] == "\n" {
			lines.append(text[startIdx ..< i])
			startIdx = next
		}
		i = next
	}

	if startIdx < text.endIndex {
		lines.append(text[startIdx ..< text.endIndex])
	}

	return lines
}

private func linesOf(_ text: String, _ span: Span) -> [Substring] {
	let startIdx = text.index(text.startIndex, offsetBy: span.index)
	let endIdx = text.index(startIdx, offsetBy: span.length)
	return sliceLines(text[startIdx ..< endIdx])
}
