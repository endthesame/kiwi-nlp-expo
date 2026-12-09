import Foundation

private struct Fixture: Decodable {
  let text: String
  let tokens: [KiwiToken]
}

@main
struct KiwiEngineTests {
  static func main() throws {
    let arguments = CommandLine.arguments
    let modelDirectory = URL(fileURLWithPath: arguments[1], isDirectory: true)
    let fixturesURL = URL(fileURLWithPath: arguments[2])
    let fixtures = try JSONDecoder().decode([Fixture].self, from: Data(contentsOf: fixturesURL))
    let cong = try KiwiModel(directory: modelDirectory, type: "cong")
    let global = try KiwiModel(directory: modelDirectory, type: "cong-global")
    let missing = try KiwiModel(directory: modelDirectory, type: "knlm")
    let cache = KiwiModelCache()

    for fixture in fixtures {
      let actual = try cache.withEngine(for: cong) { try $0.tokenize(fixture.text) }
      if actual != fixture.tokens {
        fatalError("Token mismatch for \(fixture.text)\nExpected: \(fixture.tokens)\nActual: \(actual)")
      }
    }

    try cache.withEngine(for: cong) { engine in
      do {
        _ = try engine.tokenize("먹\0다")
        fatalError("Expected embedded NUL to be rejected")
      } catch KiwiEngineError.invalidText {}
    }

    cache.unload(cong)
    let globalTokens = try cache.withEngine(for: global) { try $0.tokenize("밥을 먹었다.") }
    precondition(globalTokens.contains { $0.lemma == "먹다" })

    do {
      try cache.withEngine(for: missing) { _ in }
      fatalError("Expected a model directory without sj.knlm to reject knlm")
    } catch KiwiEngineError.nativeFailure(let message) {
      precondition(message.contains("sj.knlm"), message)
    }
    let restored = try cache.withEngine(for: cong) { try $0.tokenize(fixtures[0].text) }
    precondition(restored == fixtures[0].tokens)
    print("Passed \(fixtures.count) Kiwipiepy parity fixtures and model lifecycle checks")
  }
}
