# Changelog

All notable changes to this project are recorded in this file. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.4.0] - 2026-12-14
### Added

- Three rules read the paths a repository names: a relative link, image, reference definition or `src` and `href` of a tag in a Markdown file that names no file or folder of the repository; a code span in a Markdown file that names a path found neither from the root, nor from the file's folder, nor from a folder of the new setting `path-roots`; and a string under a key of a JSON file that the new setting `data-paths` names, which is not there. The new setting `code-spans` names the Markdown files read for code spans.

### Fixed

- The release workflow selects the Xcode that `.xcode-version` names, runs XCodeLint's own gate in place of a Makefile the repository does not hold, and publishes the tag `v<version>` and a release named for XCodeLint, with the version's section of `CHANGELOG.md` as its notes and no binary.
- The structural lint of `swift-ci.yml` builds XCodeLint and runs it on the repository on macOS, in place of a script the repository does not hold.

## [0.3.0] - 2026-12-13
### Added

- XCodeLint reads the Xcode projects, schemes and test plans of a repository, asking `xcodebuild` and `swift package` through `xcrun`, and finds a project Xcode cannot read, missing paths and packages, two files a target compiles or copies to one name, documents, scripts and the Info.plist copied into a product, an app icon that is not there, a package inside a target's folder, and schemes and test plans that name what is gone.
- Two rules read every repository: a template's placeholder left in a code file, and an asset catalogue that holds a file outside any set or an Icon Composer icon.
- The setting `xcodebuild` turns the questions to Xcode off.

## [0.2.0] - 2026-12-13
### Added

- `--settings <file>` reads the settings from a file other than `.xcodelint.json`, given as a path from the repository root.

## [0.1.0] - 2026-12-13
### Added

- `XCodeLint` checks a repository's files for duplicates, required files, the licence, the changelog, tracking markers, plan wording, long comment blocks, sibling path dependencies, `get`-prefixed names, property lists and one type to a Swift file, and reads what is particular to the repository from its `.xcodelint.json`.
- `.pre-commit-hooks.yaml` offers the lint as the pre-commit hook `xcodelint`.
