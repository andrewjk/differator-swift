/// A span of text within a source document.
///
/// `index` and `length` are character offsets into the source string.
/// `line` and `column` are 1-based and 0-based respectively, matching the
/// upstream TypeScript implementation.
public struct Span: Sendable, Equatable {
	public var index: Int
	public var length: Int
	public var line: Int
	public var column: Int

	public init(index: Int, length: Int, line: Int, column: Int) {
		self.index = index
		self.length = length
		self.line = line
		self.column = column
	}
}
