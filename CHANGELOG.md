# Changelog

## [v0.1.0]

First iOS release. It builds the official Kiwi C++ engine from upstream [v0.25.0](https://github.com/bab2min/Kiwi/releases/tag/v0.25.0), commit `6ffacb7c59da6fabf3cc7a6e6ee3652126fc6004`, and includes the matching ConG model in the offline package.

- Added on-device Korean tokenization through an asynchronous Expo API.
- Exposes morpheme forms, POS tags, base forms, lemmas, and UTF-16 offsets.
- Supports lazy model loading, explicit preparation and unloading, and local model directories.
- Includes an XCFramework for arm64 iPhones and arm64/x86_64 iOS Simulators.
- Verified with Expo SDK 56 on an iPhone 17 simulator and against Kiwipiepy 0.25.0 fixtures.

See the README for supported features, requirements, and installation.
