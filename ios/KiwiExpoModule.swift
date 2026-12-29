import ExpoModulesCore
import Foundation

public final class KiwiExpoModule: Module {
  private let cache = KiwiModelCache()
  private let queue = DispatchQueue(label: "dev.kiwiexpo.analysis", qos: .userInitiated)

  public func definition() -> ModuleDefinition {
    Name("KiwiExpo")

    Constant("engineVersion") {
      KiwiEngine.version
    }

    AsyncFunction("prepare") { (modelType: String, modelPath: String?) in
      let model = try Self.model(type: modelType, path: modelPath)
      try self.cache.withEngine(for: model) { _ in }
    }.runOnQueue(queue)

    AsyncFunction("tokenize") { (text: String, modelType: String, modelPath: String?) in
      let model = try Self.model(type: modelType, path: modelPath)
      return try self.cache.withEngine(for: model) { engine in
        try engine.tokenize(text).map(Self.tokenFields)
      }
    }.runOnQueue(queue)

    AsyncFunction("analyze") { (text: String, topN: Int, modelType: String, modelPath: String?) in
      let model = try Self.model(type: modelType, path: modelPath)
      return try self.cache.withEngine(for: model) { engine in
        try engine.analyze(text, topN: topN).map { analysis -> [String: Any] in
          ["tokens": analysis.tokens.map(Self.tokenFields), "score": Double(analysis.score)]
        }
      }
    }.runOnQueue(queue)

    AsyncFunction("splitIntoSents") { (text: String, modelType: String, modelPath: String?) in
      let model = try Self.model(type: modelType, path: modelPath)
      return try self.cache.withEngine(for: model) { engine in
        try engine.splitIntoSents(text).map { sentence -> [String: Any] in
          ["text": sentence.text, "start": sentence.start, "end": sentence.end]
        }
      }
    }.runOnQueue(queue)

    AsyncFunction("unload") { (modelType: String, modelPath: String?) in
      self.cache.unload(try Self.model(type: modelType, path: modelPath))
    }.runOnQueue(queue)
  }

  private static func tokenFields(_ token: KiwiToken) -> [String: Any] {
    [
      "form": token.form, "tag": token.tag, "start": token.start,
      "len": token.len, "end": token.end, "base_form": token.base_form, "lemma": token.lemma
    ]
  }

  private static func model(type: String, path: String?) throws -> KiwiModel {
    let directory: URL
    if let path {
      if path.hasPrefix("file://"), let url = URL(string: path), url.isFileURL,
         url.host == nil || url.host == "" || url.host == "localhost" {
        directory = url
      } else if path.hasPrefix("/") {
        directory = URL(fileURLWithPath: path, isDirectory: true)
      } else {
        throw KiwiEngineError.missingModel(path)
      }
    } else {
      let name = "KiwiExpoModel"
      guard let url = Bundle(for: KiwiExpoModule.self).url(forResource: name, withExtension: "bundle")
              ?? Bundle.main.url(forResource: name, withExtension: "bundle") else {
        throw KiwiEngineError.missingModel("\(name).bundle")
      }
      directory = url
    }
    return try KiwiModel(directory: directory, type: type)
  }
}
