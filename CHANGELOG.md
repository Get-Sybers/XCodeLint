# Changelog

All notable changes to this project are recorded in this file. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.2.0] - 2026-12-13
### Added

- `--settings <file>` reads the settings from a file other than `.xcodelint.json`, given as a path from the repository root.

## [0.1.0] - 2026-12-13
### Added

- `XCodeLint` checks a repository's files for duplicates, required files, the licence, the changelog, tracking markers, plan wording, long comment blocks, sibling path dependencies, `get`-prefixed names, property lists and one type to a Swift file, and reads what is particular to the repository from its `.xcodelint.json`.
- `.pre-commit-hooks.yaml` offers the lint as the pre-commit hook `xcodelint`.
