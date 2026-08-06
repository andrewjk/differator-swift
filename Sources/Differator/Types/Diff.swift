/// A single textual change between two documents.
///
/// `deleted` and `inserted` describe the spans that differ on each side.
/// `moved` is set when the change is detected as a move/reorder rather than
/// a true edit. `changes` carries optional word-level detail when a single
/// deleted line is replaced by a single inserted line.
public struct Diff: Sendable, Equatable {
	public var deleted: Span
	public var inserted: Span
	public var moved: Bool?
	public var changes: [CharChange]?

	public init(
		deleted: Span,
		inserted: Span,
		moved: Bool? = nil,
		changes: [CharChange]? = nil
	) {
		self.deleted = deleted
		self.inserted = inserted
		self.moved = moved
		self.changes = changes
	}
}
