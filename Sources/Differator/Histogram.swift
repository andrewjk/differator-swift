import Foundation

/// Diffs two strings line-by-line using a histogram-based anchor algorithm.
///
/// Lines that appear infrequently are preferred as anchors, which tends to
/// produce more intuitive diffs than Myers for many real-world edits.
public func histogram(_ left: String, _ right: String) -> [Diff] {
	let a = splitLines(left)
	let b = splitLines(right)
	let hashes = LineHashes(a: a, b: b)
	var ops: [Op] = []
	ops.reserveCapacity(a.count + b.count)
	hist(a, 0, a.count, b, 0, b.count, &ops, hashes)
	return toDiffs(ops: ops, a: a, b: b, aLen: left.count, bLen: right.count)
}

/// Precomputes FNV-1a hashes for every line in both inputs.
struct LineHashes {
	let a: [UInt32]
	let b: [UInt32]

	init(a: [Line], b: [Line]) {
		self.a = a.map { Self.hash($0.text) }
		self.b = b.map { Self.hash($0.text) }
	}

	@inline(__always)
	private static func hash(_ text: Substring) -> UInt32 {
		var h: UInt32 = 0x811C_9DC5
		for scalar in text.unicodeScalars {
			h ^= scalar.value
			h = h &* 0x0100_0193
		}
		return h
	}
}

private func hist(
	_ a: [Line], _ aStart0: Int, _ aEnd0: Int,
	_ b: [Line], _ bStart0: Int, _ bEnd0: Int,
	_ ops: inout [Op],
	_ hash: LineHashes
) {
	var aStart = aStart0
	var aEnd = aEnd0
	var bStart = bStart0
	var bEnd = bEnd0

	while aStart < aEnd, bStart < bEnd, a[aStart].text == b[bStart].text {
		ops.append(.equal(line: aStart))
		aStart += 1
		bStart += 1
	}

	let suffix = aEnd
	while aEnd > aStart, bEnd > bStart, a[aEnd - 1].text == b[bEnd - 1].text {
		aEnd -= 1
		bEnd -= 1
	}

	if aStart >= aEnd, bStart >= bEnd {
		emitEquals(aEnd, suffix, &ops)
		return
	}

	guard let anchor = findAnchor(a, aStart, aEnd, b, bStart, bEnd, hash) else {
		for i in aStart ..< aEnd {
			ops.append(.delete(line: i))
		}
		for j in bStart ..< bEnd {
			ops.append(.insert(line: j))
		}
		emitEquals(aEnd, suffix, &ops)
		return
	}

	hist(a, aStart, anchor.a, b, bStart, anchor.b, &ops, hash)
	ops.append(.equal(line: anchor.a))
	hist(a, anchor.a + 1, aEnd, b, anchor.b + 1, bEnd, &ops, hash)
	emitEquals(aEnd, suffix, &ops)
}

@inline(__always)
private func emitEquals(_ start: Int, _ end: Int, _ ops: inout [Op]) {
	for i in start ..< end {
		ops.append(.equal(line: i))
	}
}

private func findAnchor(
	_ a: [Line], _ aStart: Int, _ aEnd: Int,
	_ b: [Line], _ bStart: Int, _ bEnd: Int,
	_ hash: LineHashes
) -> (a: Int, b: Int)? {
	var countA: [UInt32: Int] = [:]
	for i in aStart ..< aEnd {
		countA[hash.a[i], default: 0] += 1
	}

	var countB: [UInt32: Int] = [:]
	var firstB: [UInt32: Int] = [:]
	for j in bStart ..< bEnd {
		let h = hash.b[j]
		if countA[h] == nil {
			continue
		}
		countB[h, default: 0] += 1
		if firstB[h] == nil {
			firstB[h] = j
		}
	}

	let aMid = (Double(aStart) + Double(aEnd)) / 2
	let bMid = (Double(bStart) + Double(bEnd)) / 2
	let radius = Double(aEnd - aStart) / 4

	var bestA = -1
	var bestB = -1
	var bestTotal = Int.max
	var bestScore = Double.infinity

	for i in aStart ..< aEnd {
		let h = hash.a[i]
		guard let cb = countB[h], let j = firstB[h] else { continue }
		if a[i].text != b[j].text {
			continue
		}
		let total = (countA[h] ?? 0) + cb
		let score = abs(Double(i) - aMid) + abs(Double(j) - bMid)
		if total < bestTotal || (total == bestTotal && score < bestScore) {
			bestTotal = total
			bestA = i
			bestB = j
			bestScore = score
		}
		if total == 2, score <= radius {
			break
		}
	}

	if bestA == -1 {
		return nil
	}
	return (a: bestA, b: bestB)
}
