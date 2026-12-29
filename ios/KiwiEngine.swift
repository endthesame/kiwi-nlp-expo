import CKiwiExpo
import Foundation

struct KiwiToken: Codable, Equatable {
  let form: String
  let tag: String
  let start: Int
  let len: Int
  let end: Int
  let base_form: String
  let lemma: String
}

struct KiwiAnalysis {
  let tokens: [KiwiToken]
  let score: Float
}

struct KiwiSentence: Equatable {
  let text: String
  let start: Int
  let end: Int
}

enum KiwiEngineError: LocalizedError {
  case unsupportedModel(String)
  case missingModel(String)
  case invalidText
  case nativeFailure(String)

  var errorDescription: String? {
    switch self {
    case let .unsupportedModel(model):
      return "Unsupported Kiwi model type: \(model)."
    case let .missingModel(path):
      return "Kiwi model directory is unavailable: \(path). Run npm run prepare:model or pass modelPath."
    case .invalidText:
      return "Kiwi input cannot contain an embedded NUL character."
    case let .nativeFailure(message):
      return message
    }
  }
}

struct KiwiModel: Equatable {
  let directory: URL
  let type: String
  let buildFlags: Int32

  init(directory: URL, type: String) throws {
    self.directory = directory.standardizedFileURL
    self.type = type
    switch type {
    case "cong": buildFlags = Int32(KIWI_BUILD_MODEL_TYPE_CONG)
    case "cong-global": buildFlags = Int32(KIWI_BUILD_MODEL_TYPE_CONG_GLOBAL)
    case "knlm": buildFlags = Int32(KIWI_BUILD_MODEL_TYPE_KNLM)
    case "sbg": buildFlags = Int32(KIWI_BUILD_MODEL_TYPE_SBG)
    default: throw KiwiEngineError.unsupportedModel(type)
    }
  }
}

final class KiwiEngine {
  static let version = String(cString: kiwi_version())
  private let handle: kiwi_h

  init(model: KiwiModel) throws {
    var isDirectory: ObjCBool = false
    let path = model.directory.path
    guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
          isDirectory.boolValue else {
      throw KiwiEngineError.missingModel(path)
    }

    let flags = Int32(KIWI_BUILD_DEFAULT) | model.buildFlags
    guard let handle = path.withCString({ kiwi_init($0, 1, flags, 0) }) else {
      throw Self.failure("Kiwi could not load \(model.type) from \(path)")
    }
    self.handle = handle
  }

  deinit {
    kiwi_close(handle)
  }

  private static let matchOptions = Int32(KIWI_MATCH_ALL | KIWI_MATCH_OOV_CHR_MODEL)

  private static func input(_ text: String) throws -> [UInt16] {
    var utf16 = Array(text.utf16)
    guard !utf16.contains(0) else { throw KiwiEngineError.invalidText }
    utf16.append(0)
    return utf16
  }

  func splitIntoSents(_ text: String) throws -> [KiwiSentence] {
    guard !text.isEmpty else { return [] }
    let input = try Self.input(text)
    guard let result = input.withUnsafeBufferPointer({
      kiwi_split_into_sents_w(handle, $0.baseAddress, Self.matchOptions, nil)
    }) else {
      throw Self.failure("Kiwi could not split the text")
    }
    defer { kiwi_ss_close(result) }

    let count = kiwi_ss_size(result)
    guard count >= 0 else { throw Self.failure("Kiwi could not read the sentence count") }
    return try (0..<count).map { index in
      let start = Int(kiwi_ss_begin_position(result, index))
      let end = Int(kiwi_ss_end_position(result, index))
      guard start >= 0, end >= start, end < input.count else {
        throw KiwiEngineError.nativeFailure("Kiwi returned an invalid sentence range")
      }
      let sentence = String(decoding: input[start..<end], as: UTF16.self)
      return KiwiSentence(text: sentence, start: start, end: end)
    }
  }

  func tokenize(_ text: String) throws -> [KiwiToken] {
    try analyze(text, topN: 1).first?.tokens ?? []
  }

  func analyze(_ text: String, topN: Int) throws -> [KiwiAnalysis] {
    guard (1...100).contains(topN) else {
      throw KiwiEngineError.nativeFailure("topN must be between 1 and 100")
    }
    guard !text.isEmpty else { return [KiwiAnalysis(tokens: [], score: 0)] }
    let utf16 = try Self.input(text)

    var options = kiwi_analyze_option_t()
    options.match_options = Self.matchOptions
    options.dialect_cost = 3
    options.typo_threshold = 2.5
    guard let result = utf16.withUnsafeBufferPointer({
      kiwi_analyze_w(handle, $0.baseAddress, Int32(topN), options, nil)
    }) else {
      throw Self.failure("Kiwi could not tokenize the text")
    }
    defer { kiwi_res_close(result) }

    let candidates = kiwi_res_size(result)
    guard candidates >= 0 else { throw Self.failure("Kiwi could not read the analysis") }
    return try (0..<candidates).map { candidate in
      KiwiAnalysis(
        tokens: try tokens(result, candidate: candidate),
        score: kiwi_res_prob(result, candidate)
      )
    }
  }

  private func tokens(_ result: kiwi_res_h, candidate: Int32) throws -> [KiwiToken] {
    let count = kiwi_res_word_num(result, candidate)
    guard count >= 0 else { throw Self.failure("Kiwi could not read the token count") }

    return try (0..<count).map { index in
      guard let formPointer = kiwi_res_form(result, candidate, index),
            let tagPointer = kiwi_res_tag(result, candidate, index),
            let info = kiwi_res_token_info(result, candidate, index) else {
        throw Self.failure("Kiwi could not read a token")
      }
      let form = String(cString: formPointer)
      var tag = String(cString: tagPointer)
      // Kiwipiepy also marks regular predicates with the ambiguous stem 이르.
      if form == "이르", ["VV", "VA", "VX", "XSA"].contains(tag) {
        tag += "-R"
      }
      let start = Int(info.pointee.chr_position)
      let length = Int(info.pointee.length)
      return KiwiToken(
        form: form, tag: tag, start: start, len: length, end: start + length,
        base_form: baseForm(result: result, candidate: candidate, index: index),
        lemma: Self.lemma(form: form, tag: tag)
      )
    }
  }

  private func baseForm(result: kiwi_res_h, candidate: Int32, index: Int32) -> String {
    let id = kiwi_res_morpheme_id(result, candidate, index, handle)
    guard id >= 0 else { return "" }
    let morpheme = kiwi_get_morpheme_info(handle, UInt32(id))
    let baseID = morpheme.orig_morpheme_id == 0 ? UInt32(id) : morpheme.orig_morpheme_id
    guard let pointer = kiwi_get_morpheme_form(handle, baseID) else { return "" }
    defer { kiwi_free_morpheme_form(pointer) }
    return String(cString: pointer)
  }

  private static func lemma(form: String, tag: String) -> String {
    // Kiwipiepy appends 다 to predicates, including irregular variants.
    switch tag.split(separator: "-").first {
    case "VV", "VA", "VX", "VCP", "VCN": return form + "다"
    default: return form
    }
  }

  private static func failure(_ message: String) -> KiwiEngineError {
    let details = kiwi_error().map { String(cString: $0) }
    return .nativeFailure(details.map { "\(message): \($0)" } ?? message)
  }
}

final class KiwiModelCache {
  private let lock = NSLock()
  private var active: (model: KiwiModel, engine: KiwiEngine)?

  func withEngine<T>(for model: KiwiModel, _ operation: (KiwiEngine) throws -> T) throws -> T {
    lock.lock()
    defer { lock.unlock() }

    if let active, active.model == model {
      return try operation(active.engine)
    }
    active = nil
    let engine = try KiwiEngine(model: model)
    active = (model, engine)
    return try operation(engine)
  }

  func unload(_ model: KiwiModel) {
    lock.lock()
    defer { lock.unlock() }
    if active?.model == model { active = nil }
  }
}
