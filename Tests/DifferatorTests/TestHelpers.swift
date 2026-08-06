@testable import Differator
import Foundation

@inline(__always)
func span(_ index: Int, _ length: Int, _ line: Int, _ column: Int) -> Span {
	Span(index: index, length: length, line: line, column: column)
}

@inline(__always)
func diff(_ deleted: Span, _ inserted: Span) -> Diff {
	Diff(deleted: deleted, inserted: inserted)
}

@inline(__always)
func change(
	_ deleted: (index: Int, length: Int),
	_ inserted: (index: Int, length: Int)
) -> CharChange {
	CharChange(
		deleted: CharChange.Range(index: deleted.index, length: deleted.length),
		inserted: CharChange.Range(index: inserted.index, length: inserted.length)
	)
}

func content(_ text: String, _ span: Span) -> String {
	let start = text.index(text.startIndex, offsetBy: span.index)
	let end = text.index(start, offsetBy: span.length)
	return String(text[start ..< end])
}

func reconstruct(_ left: String, _ right: String, _ diffs: [Diff]) -> String {
	var out = ""
	var posIdx = left.startIndex
	for d in diffs {
		let delIdx = left.index(left.startIndex, offsetBy: d.deleted.index)
		out += left[posIdx ..< delIdx]
		let insStart = right.index(right.startIndex, offsetBy: d.inserted.index)
		let insEnd = right.index(insStart, offsetBy: d.inserted.length)
		out += right[insStart ..< insEnd]
		posIdx = left.index(left.startIndex, offsetBy: d.deleted.index + d.deleted.length)
	}
	out += left[posIdx...]
	return out
}
