import Foundation

/// Diffs two strings line-by-line using the Myers shortest-edit-script
/// algorithm.
///
/// Returns a list of `Diff` entries whose `deleted` and `inserted` spans
/// reference character ranges of the inputs.
public func myers(_ left: String, _ right: String) -> [Diff] {
	let a = splitLines(left)
	let b = splitLines(right)
	return toDiffs(
		ops: diffLines(a, b),
		a: a,
		b: b,
		aLen: left.count,
		bLen: right.count
	)
}

private func diffLines(_ a: [Line], _ b: [Line]) -> [Op] {
	let n = a.count
	let m = b.count
	let max = n + m

	if max == 0 {
		return []
	}

	let offset = max
	var v = [Int](repeating: 0, count: 2 * max + 1)
	var trace: [[Int]] = []
	trace.reserveCapacity(max + 1)

	var dDone = 0

	outer: for d in 0 ... max {
		trace.append(v)
		var k = -d
		while k <= d {
			let x: Int
			if k == -d || (k != d && v[offset + k - 1] < v[offset + k + 1]) {
				x = v[offset + k + 1]
			} else {
				x = v[offset + k - 1] + 1
			}
			var y = x - k
			var xi = x
			while xi < n, y < m, a[xi].text == b[y].text {
				xi += 1
				y += 1
			}
			v[offset + k] = xi
			if xi >= n, y >= m {
				dDone = d
				break outer
			}
			k += 2
		}
	}

	var ops: [Op] = []
	ops.reserveCapacity(dDone + n + m)
	var x = n
	var y = m

	for d in stride(from: dDone, to: 0, by: -1) {
		let prev = trace[d]
		let k = x - y
		let prevK: Int
		if k == -d || (k != d && prev[offset + k - 1] < prev[offset + k + 1]) {
			prevK = k + 1
		} else {
			prevK = k - 1
		}
		let prevX = prev[offset + prevK]
		let prevY = prevX - prevK
		while x > prevX, y > prevY {
			ops.append(.equal(line: x - 1))
			x -= 1
			y -= 1
		}
		if x == prevX {
			ops.append(.insert(line: y - 1))
			y -= 1
		} else {
			ops.append(.delete(line: x - 1))
			x -= 1
		}
	}

	while x > 0, y > 0 {
		ops.append(.equal(line: x - 1))
		x -= 1
		y -= 1
	}

	ops.reverse()
	return ops
}
