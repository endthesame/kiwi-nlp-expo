# Kiwi for Expo on iOS

`kiwi-nlp-expo` brings on-device Korean morphological analysis to Expo apps. Release `0.1.0` wraps the official [Kiwi C++ v0.25.0](https://github.com/bab2min/Kiwi/releases/tag/v0.25.0) engine and includes its matching ConG model in the offline package. [Upstream build metadata](kiwi-upstream.json) records the exact source commit and model checksum.

## Install

Requires iOS 16.4 or later and an Expo app with a custom native build. Expo SDK 56 is the tested version. The native module requires a development or release build of your app.

Download `kiwi-nlp-expo-0.1.0.tgz` and its checksum from [GitHub Releases](https://github.com/endthesame/kiwi-nlp-expo/releases). From your app directory, install the archive and rebuild the app.

```sh
npm install /path/to/kiwi-nlp-expo-0.1.0.tgz
npx expo run:ios
```

The archive includes the compiled XCFramework and model files. Analysis works offline once the app is installed.

## Usage

```ts
import { Kiwi } from 'kiwi-nlp-expo';

const kiwi = new Kiwi({ modelType: 'cong' });
const tokens = await kiwi.tokenize('밥을 먹었다.');

console.log(tokens.find(token => token.tag === 'VV'));
// { form: '먹', tag: 'VV', start: 3, len: 1, end: 4, base_form: '먹', lemma: '먹다' }
```

- `tokenize(text)` returns the highest-ranked analysis as tokens.
- `prepare()` loads the selected model in advance. The first call to `tokenize()` otherwise loads it lazily.
- `unload()` releases the selected model if it is active. The native module holds one analyzer in memory and releases it when another model is selected.

`form`, `tag`, `base_form`, and `lemma` follow the Kiwipiepy token conventions. Each lemma belongs to a morpheme. Positions are zero-based UTF-16 code units, with an exclusive `end`, so you can use `text.slice(start, end)`. Token spans can overlap.

## Models

The bundled `cong` model is the default. `cong-global` uses the same model file with global context enabled. Both require the shared morphology and dictionary files from the same model archive.

Set `modelPath` to an absolute path or a local `file://` URI to use a directory managed by your app. `knlm` and `sbg` require compatible model files that are not in the bundled archive. The native module attempts only the selected model type.

## Feature status

| Feature | Status in 0.1.0 |
| --- | --- |
| iOS | Implemented and tested on the iPhone 17 simulator. The XCFramework includes an iPhone slice. |
| Top-ranked morphological tokenization | Implemented |
| POS tags, base forms, lemmas, and token positions | Implemented |
| Model selection, lazy loading, and unloading | Implemented |
| Multiple ranked analyses with scores | Out of scope for this release |
| Sentence splitting, user dictionaries, typo correction, and spacing | Out of scope for this release |
| Android and web | Out of scope for this release |

[Changelog](CHANGELOG.md)

## Build from source

Install Node.js 24, Xcode with the iOS SDK, CocoaPods, and CMake on macOS.

```sh
npm ci
npm run build
npm run build:ios
npm run prepare:model
npm run pack:release
npm --prefix example install --no-package-lock
npm --prefix example run ios
```

`npm test` compiles the core for macOS and checks the Swift API against Kiwipiepy 0.25.0 fixtures, including token offsets, model switching, and missing model files. See the [release process](docs/RELEASING.md) for packaging and CI.

## License

Apache-2.0. The upstream code, bundled model, and third-party notices are documented in [LICENSE](LICENSE) and [NOTICE](NOTICE).
