# Changelog

All notable changes to this project are recorded in this file. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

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
