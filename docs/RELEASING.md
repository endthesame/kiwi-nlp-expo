# Releasing

The Git repository tracks source, tests, examples, and build scripts. Generated JavaScript, the XCFramework, the model bundle, and release archives are generated outside Git. Each release includes a core archive with the compiled module, an offline archive with the same module and model bundle, and the original ConG model archive. Each archive has a SHA-256 file.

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

1. Set the module version in `package.json`, update `package-lock.json`, update the archive reference in `example/package.json` and the installation examples in `README.md`, and add a matching `## [vX.Y.Z]` entry to `CHANGELOG.md`. Update `kiwi-upstream.json` and the parity fixtures when upgrading Kiwi or its model.
2. Push the release commit to `main` and check that the iOS workflow passes.
3. Push the annotated tag for that commit.

```sh
git tag -a v0.1.1 -m "Release v0.1.1"
git push origin v0.1.1
```

The tag workflow tests the tagged commit, builds the XCFramework once, checks a clean Expo consumer with the core package, and publishes all three archives and their SHA-256 files. It uses the repository's built-in GitHub Actions token. Publishing to the npm registry would be a separate workflow.

## Verify locally

```sh
npm ci
npm run build
npm test
npm run build:ios
npm run pack:release
bash scripts/check-release.sh core
```

`npm test` prepares the checksum-verified model for the native tests. `npm run pack:release` also prepares that model and writes the archives and checksums to `dist/`. Use `bash scripts/check-release.sh offline` to check the bundled-model variant in a clean Expo app.
