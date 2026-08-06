import Foundation

enum FixtureLoader {
	static func load(_ name: String) throws -> String {
		guard let url = Bundle.module.url(
			forResource: name,
			withExtension: "txt",
			subdirectory: "Fixtures"
		) else {
			throw FixtureError.notFound(name)
		}
		return try String(contentsOf: url, encoding: .utf8)
	}
}

enum FixtureError: Error {
	case notFound(String)
}
