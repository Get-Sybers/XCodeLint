# XCodeLint

XCodeLint checks the files of a repository that holds a Swift package or an Xcode project. It reads the files that
git tracks or would track, and prints one line for each finding, then their count. It exits with 0 when nothing is
found, 1 when something is, and 2 when it cannot run.

## Rules

| Rule | Finding |
| --- | --- |
| Duplicates | a file identical to another, except empty files, links and `.golden` files |
| Required files | a file that the settings require is missing |
| Licence | the licence file does not open with the title of the licence that the settings name, or the declaring file has no `Licence: <name>` line |
| Changelog | `CHANGELOG.md` has no `## [Unreleased]` section |
| Tracking markers | a code file or a doc holds a tracking marker word |
| Plan wording | a doc holds plan or status wording, or a tick box |
| Comment blocks | a comment block runs longer than three lines |
| Sibling paths | a committed `Package.swift` depends on a package beside the repository |
| Prefixed names | a Swift function is named `get` and a capital |
| Property lists | a `.plist` or `.entitlements` file is not a well-formed property list |
| Type files | a Swift source holds a second top-level type, is not named for its type, or holds extensions under a name other than `Type+Concern.swift` |

A folder named `testdata` holds fixtures, and no rule reads it.

## Settings

A repository describes itself in `.xcodelint.json` at its root, or in the file that `--settings <file>` names, a
path from the root that must exist. Every key may be left out.

| Key | Holds | Default |
| --- | --- | --- |
| `required` | the paths of the files that must be present | none |
| `licence` | `file`, the licence file; `name`, the licence's name, such as `MIT`; `declared-in`, the file that declares it | no licence check |
| `skip` | the paths that no rule reads, as prefixes | none |
| `docs` | the docs: a file, or a folder ending in `/` whose Markdown files directly inside it are docs | `README.md` |
| `sources` | the folders whose Swift files hold one type each, as prefixes | `Sources/` |

In `skip` and `sources`, a path component that is `*` stands for any one component, as in `Packages/*/Sources/`. An
unknown key, or a value of the wrong kind, stops the lint with exit status 2.

```json
{
  "required": ["LICENSE", "README.md", "CHANGELOG.md", ".gitignore"],
  "licence": { "file": "LICENSE", "name": "MIT", "declared-in": "README.md" },
  "skip": ["archive/"],
  "docs": ["README.md", "docs/"],
  "sources": ["Sources/"]
}
```

## Running it

From a checkout of this repository:

```bash
swift run --package-path <path-to-XCodeLint> XCodeLint [--settings <file>] [repository-root]
```

As a [pre-commit](https://pre-commit.com) hook:

```yaml
- repo: https://github.com/Get-Sybers/XCodeLint
  rev: v0.2.0
  hooks:
    - id: xcodelint
      args: [--settings, Configuration/xcodelint.json]
```

The root defaults to the current folder, and `args` may be left out when the settings are in `.xcodelint.json`.

## Licence

Licence: MIT. The text is in [LICENSE](LICENSE).
