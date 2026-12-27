# Changelog

## [v0.2.0]

Rebuild your iOS app after upgrading to register both new native methods. Existing ConG downloads for Kiwi v0.25.0 can be reused.

- Add `analyze(text, topN)` for ranked token sequences and their Kiwi scores.
- Add `splitIntoSents(text)` for sentence text and UTF-16 offsets.

## [v0.1.1]

- Ship a core archive for apps that manage model downloads and an offline archive with ConG bundled.
- Attach the original ConG model archive and its SHA-256 checksum to GitHub Releases.
- Document runtime model delivery from this repository. The native engine remains on Kiwi C++ v0.25.0.

## [v0.1.0]

First iOS release. It builds the official Kiwi C++ engine from upstream [v0.25.0](https://github.com/bab2min/Kiwi/releases/tag/v0.25.0), commit `6ffacb7c59da6fabf3cc7a6e6ee3652126fc6004`, and includes the matching ConG model in the offline package.

- Added on-device Korean tokenization through an asynchronous Expo API.
- Exposes morpheme forms, POS tags, base forms, lemmas, and UTF-16 offsets.
- Supports lazy model loading, explicit preparation and unloading, and local model directories.
- Includes an XCFramework for arm64 iPhones and arm64/x86_64 iOS Simulators.
- Verified with Expo SDK 56 on an iPhone 17 simulator and against Kiwipiepy 0.25.0 fixtures.

See the README for supported features, requirements, and installation.
