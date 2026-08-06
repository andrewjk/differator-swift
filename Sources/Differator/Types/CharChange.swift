/// A character- or word-level change inside a single replaced line.
public struct CharChange: Sendable, Equatable {
	/// A character range within one side of a replaced line.
	public struct Range: Sendable, Equatable {
		public var index: Int
		public var length: Int

		public init(index: Int, length: Int) {
			self.index = index
			self.length = length
		}
	}

	public var deleted: Range
	public var inserted: Range

	public init(deleted: Range, inserted: Range) {
		self.deleted = deleted
		self.inserted = inserted
	}
}
