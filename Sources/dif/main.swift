import Differator
import Foundation

typealias DiffFn = (String, String) -> [Diff]

let algorithms: [String: DiffFn] = [
	"myers": myers,
	"histogram": histogram,
	"combined": combined,
]

func fail(_ message: String) -> Never {
	FileHandle.standardError.write(Data((message + "\n").utf8))
	FileHandle.standardError.write(
		Data("usage: dif [--mode myers|histogram|combined] <file1> <file2>\n".utf8)
	)
	exit(1)
}

let arguments = Array(CommandLine.arguments.dropFirst())
var mode = "combined"
var files: [String] = []

var iter = arguments.makeIterator()
while let arg = iter.next() {
	if arg == "--mode" || arg == "-m" {
		guard let next = iter.next() else { fail("missing value for \(arg)") }
		mode = next
	} else if arg.hasPrefix("--mode=") {
		mode = String(arg.dropFirst("--mode=".count))
	} else {
		files.append(arg)
	}
}

guard let diffFn = algorithms[mode] else {
	fail("unknown mode \"\(mode)\", expected myers, histogram, or combined")
}

guard files.count == 2 else {
	fail("expected exactly two files")
}

let left: String
let right: String
do {
	left = try String(contentsOfFile: files[0], encoding: .utf8)
	right = try String(contentsOfFile: files[1], encoding: .utf8)
} catch {
	fail("could not read file: \(error.localizedDescription)")
}

let isTTY = isatty(fileno(stdout)) != 0
let output: String
if isTTY {
	output = renderConsole(left, right, diffFn(left, right))
} else {
	output = renderText(left, right, diffFn(left, right))
}

print(output)
