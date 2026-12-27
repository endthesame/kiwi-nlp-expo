# Kiwi for Expo on iOS

`kiwi-nlp-expo` brings on-device Korean morphological analysis to Expo apps. Release `0.1.1` wraps the official [Kiwi C++ v0.25.0](https://github.com/bab2min/Kiwi/releases/tag/v0.25.0) engine and includes its matching ConG model in the offline package. [Upstream build metadata](kiwi-upstream.json) records the exact source commit and model checksum.

## Install

Requires iOS 16.4 or later and an Expo app with a custom native build. Expo SDK 56 is the tested version. The native module requires a development or release build of your app.

Choose an npm-compatible archive from [GitHub Releases](https://github.com/endthesame/kiwi-nlp-expo/releases/tag/v0.1.1).

| Archive | Model delivery |
| --- | --- |
| `kiwi-nlp-expo-0.1.1-core.tgz` | Includes the compiled XCFramework. Your app provides the model files at runtime. |
| `kiwi-nlp-expo-0.1.1-offline.tgz` | Includes the same XCFramework and the ConG model. Analysis is available offline after installation. |

From your app directory, install one archive and rebuild the app.

```sh
npm install /path/to/kiwi-nlp-expo-0.1.1-offline.tgz
npx expo run:ios
```

To use the core archive, substitute `kiwi-nlp-expo-0.1.1-core.tgz` and follow the model download instructions below.

## Usage

```ts
import { Kiwi } from 'kiwi-nlp-expo';

const kiwi = new Kiwi({ modelType: 'cong' });
const tokens = await kiwi.tokenize('밥을 먹었다.');

console.log(tokens.find(token => token.tag === 'VV'));
// { form: '먹', tag: 'VV', start: 3, len: 1, end: 4, base_form: '먹', lemma: '먹다' }
```

- `tokenize(text)` returns the highest-ranked analysis as tokens.
- `prepare()` loads the selected model in advance. Otherwise, the first analysis or sentence split loads it lazily.
- `unload()` releases the selected model if it is active. The native module holds one analyzer in memory and releases it when another model is selected.

`form`, `tag`, `base_form`, and `lemma` follow the Kiwipiepy token conventions. Each lemma belongs to a morpheme. Positions are zero-based UTF-16 code units, with an exclusive `end`, so you can use `text.slice(start, end)`. Token spans can overlap.

### Ranked analyses and sentence splitting (unreleased)

These methods require a native build from the current source. The v0.1.1 archives predate both methods.

```ts
const text = '🍚 밥을 먹었다.  집에 갔다.';
const sentences = await kiwi.splitIntoSents(text);
// [{ text: '🍚 밥을 먹었다.', start: 0, end: 10 },
//  { text: '집에 갔다.', start: 12, end: 18 }]

for (const [tokens, score] of await kiwi.analyze('밥을 먹었다.', 3)) {
  console.log(score, tokens.map(token => token.lemma));
}
```

`splitIntoSents(text)` returns sentence spans in the original text. Use `text.slice(start, end)` to retrieve each sentence. When analyzing a sentence separately, add its `start` to token offsets to locate them in the original text.

`analyze(text, topN = 1)` returns up to `topN` pairs of tokens and a model score, highest first. Pass an integer from 1 to 100. For the same input, a higher score means Kiwi prefers that analysis.

## Models

`cong` is the default model type. `cong-global` uses the same model file with global context enabled. Both require the shared morphology and dictionary files from the same model archive.

Set `modelPath` to an absolute path or a local `file://` URI to use a directory managed by your app. `knlm` and `sbg` require compatible model files that are not in the bundled archive. The native module attempts only the selected model type.

### Download ConG at runtime

Use the versioned model assets from this repository's release.

- [ConG model archive for Kiwi v0.25.0](https://github.com/endthesame/kiwi-nlp-expo/releases/download/v0.1.1/kiwi_model_v0.25.0_base.tgz)
- [SHA-256 checksum](https://github.com/endthesame/kiwi-nlp-expo/releases/download/v0.1.1/kiwi_model_v0.25.0_base.tgz.sha256)

The model asset is the original upstream archive. Pin the versioned download URL and the SHA-256 from [`kiwi-upstream.json`](kiwi-upstream.json) in your app. Download once, verify the archive, and extract it to app-managed persistent storage. Pass the extracted `models/cong/base` directory, which contains `cong.mdl`, `sj.morph`, and the dictionaries, to Kiwi.

```ts
const kiwi = new Kiwi({ modelType: 'cong', modelPath: localModelDirectory });
const tokens = await kiwi.tokenize('밥을 먹었다.');
```

Your app handles downloading, extraction, and storage. Later sessions can reuse the extracted directory offline. `unload()` releases the analyzer from memory. The app can delete the downloaded files separately.

## Feature status

| Feature | Status |
| --- | --- |
| iOS | Implemented and tested on the iPhone 17 simulator. The XCFramework includes an iPhone slice. |
| Top-ranked morphological tokenization | Implemented |
| POS tags, base forms, lemmas, and token positions | Implemented |
| Model selection, lazy loading, and unloading | Implemented |
| Multiple ranked analyses with scores and sentence splitting | Implemented on main (unreleased) |
| User dictionaries, typo correction, and spacing | Unavailable |
| Android and web | Out of scope for this release |

[Changelog](CHANGELOG.md)

## Build from source

Install Node.js 24, Xcode with the iOS SDK, CocoaPods, and CMake on macOS.

```sh
npm ci
npm run build
npm run build:ios
npm run pack:release
npm --prefix example install --no-package-lock
npm --prefix example run ios
```

`npm test` compiles the core for macOS and checks the Swift API against Kiwipiepy 0.25.0 fixtures, including token offsets, model switching, and missing model files. See the [release process](docs/RELEASING.md) for packaging and CI.

## License

Apache-2.0. The upstream code, bundled model, and third-party notices are documented in [LICENSE](LICENSE) and [NOTICE](NOTICE).
