# Releasing

The Git repository tracks source, tests, examples, and build scripts. Generated JavaScript, the XCFramework, the model bundle, and release archives are generated outside Git. The release archive contains the compiled module and the offline model.

## Set up the repository

Create an empty public GitHub repository. Leave the README, license, and .gitignore options unchecked because these files already exist locally. Before committing, set the module's public URLs from the repository root.

```sh
npm pkg set \
  'repository.type=git' \
  'repository.url=https://github.com/OWNER/kiwi-nlp-expo.git' \
  'homepage=https://github.com/OWNER/kiwi-nlp-expo#readme' \
  'bugs.url=https://github.com/OWNER/kiwi-nlp-expo/issues'
```

Run `git init -b main` if this checkout has no local Git repository. Then commit the source and push it to the empty GitHub repository.

```sh
git add .
git status --short
git commit -m "Prepare the initial iOS release"
git remote add origin https://github.com/OWNER/kiwi-nlp-expo.git
git push -u origin main
```

## Publish a release

1. Set the module version in `package.json`, update `package-lock.json`, and add a matching `## [vX.Y.Z]` entry to `CHANGELOG.md`. Update `kiwi-upstream.json` and the parity fixtures when upgrading Kiwi or its model.
2. Push the release commit to `main` and check that the iOS workflow passes.
3. Push the annotated tag for that commit.

```sh
git tag -a v0.1.0 -m "Release v0.1.0"
git push origin v0.1.0
```

The tag workflow tests the tagged commit, checks the package by building a clean Expo consumer, and publishes the offline `.tgz` and its SHA-256 file. It uses the repository's built-in GitHub Actions token. Publishing to the npm registry would be a separate workflow.

## Verify locally

```sh
npm ci
npm run build
npm test
npm run build:ios
npm run pack:release
bash scripts/check-release.sh
```

`npm test` prepares the checksum-verified model for the native tests. Run `npm run prepare:model` explicitly when packaging without running tests. The release package and checksum are written to `dist/`.
