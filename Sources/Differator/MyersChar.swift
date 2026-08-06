import Foundation

/// Diffs two strings character-by-character using Myers and returns the
/// coalesced changes.
public func myersChar(_ a: some StringProtocol, _ b: some StringProtocol) -> [CharChange] {
	let aa = Array(a)
	let bb = Array(b)
	let ops = diffArrays(aa, bb)

	var changes: [CharChange] = []
	var aPos = 0
	var bPos = 0
	var delStart = -1
	var insStart = -1

	func flush() {
		if delStart == -1 && insStart == -1 {
			return
		}
		let delIndex = delStart == -1 ? aPos : delStart
		let insIndex = insStart == -1 ? bPos : insStart
		changes.append(
			CharChange(
				deleted: CharChange.Range(index: delIndex, length: aPos - delIndex),
				inserted: CharChange.Range(index: insIndex, length: bPos - insIndex)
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
	return changes
}
