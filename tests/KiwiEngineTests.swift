import Foundation

private struct Fixture: Decodable {
  let text: String
  let tokens: [KiwiToken]
}

@main
struct KiwiEngineTests {
  static func main() throws {
    let arguments = CommandLine.arguments
    precondition(KiwiEngine.version == "0.26.0", "Unexpected engine: \(KiwiEngine.version)")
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
      // Reference scores and tags from Kiwipiepy 0.26.0 with ConG.
      let analyses = try engine.analyze("밥을 먹었다.", topN: 3)
      let best = try engine.tokenize("밥을 먹었다.")
      precondition(analyses.count == 3 && analyses[0].tokens == best)
      precondition(analyses[1].tokens[2].tag == "VX")
      precondition(analyses[2].tokens[4].tag == "EC")
      let scores: [Float] = [-14.94496, -24.42006, -24.89893]
      for (analysis, expected) in zip(analyses, scores) {
        precondition(abs(analysis.score - expected) < 0.01, "Unexpected score: \(analysis.score)")
      }

      let sentences = try engine.splitIntoSents("🍚 밥을 먹었다.  집에 갔다.")
      precondition(sentences == [
        KiwiSentence(text: "🍚 밥을 먹었다.", start: 0, end: 10),
        KiwiSentence(text: "집에 갔다.", start: 12, end: 18)
      ])
      let trailingEmoji = try engine.splitIntoSents("좋다! 😀 다음 문장.")
      precondition(trailingEmoji == [
        KiwiSentence(text: "좋다! 😀", start: 0, end: 6),
        KiwiSentence(text: "다음 문장.", start: 7, end: 13)
      ])
      let empty = try engine.analyze("", topN: 3)
      precondition(empty.count == 1 && empty[0].tokens.isEmpty && empty[0].score == 0)
      let noSentences = try engine.splitIntoSents("")
      precondition(noSentences.isEmpty)
      do {
        _ = try engine.splitIntoSents("먹\0다")
        fatalError("Expected sentence splitting to reject embedded NUL")
      } catch KiwiEngineError.invalidText {}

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
    print("Passed \(fixtures.count) fixtures, ranked analysis, sentence splitting and model lifecycle checks")
  }
}
