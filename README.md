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
| Placeholders | a code file still holds a template's placeholder, the token Xcode draws for a name to fill in |
| Asset catalogues | a file in an `.xcassets` sits outside any asset set, or an Icon Composer `.icon` sits inside a catalogue |
| Links | a relative link or image, a reference definition, or the `src` or `href` of a tag in a Markdown file names a path that is not there |
| Code span paths | a code span in a Markdown file names a repository path that is not there |
| Data paths | a JSON file that the settings name holds a path that is not there, under a key they name |

A folder named `testdata` holds fixtures, and no rule reads it.

## Paths

The paths of a repository are the files that git lists and the disk holds, and the folders that hold them. A file
that the settings skip is still there for a link to name, a file deleted from the working tree is not, and every path
under a folder that git lists whole, such as a submodule, is there. A name matches in its own case alone.

A link is read from every Markdown file: the destination of a link, an image or a reference definition, and the value
of `src` or `href` in a tag. A destination with a scheme, such as `https:`, `mailto:` or `doc:`, one that opens with
`#` or `//`, a DocC link, and what a code span or a fenced block holds, are left alone. The fragment and the query are
dropped, percent escapes such as `%20` are decoded, and the path is read from the file's folder, or from the root when
it opens with `/`.

A code span is read as a path when it holds letters, digits and `._-/+@` alone, has a slash between two names, does
not open with a slash, and ends in a slash or in a name with an extension that holds a letter. So
`Sources/XCodeLint/Rules.swift` and `Tests/XCodeLintTests/` are paths, and `origin/main`, `Sources/*/`,
`schemas/<version>/`, `text/html`, `v1/2.0` and `Foo/bar(_:)` are not. A span of two backticks is a DocC symbol link,
and is not read. The path is looked for from the root, from the file's folder and from each of `path-roots`; a path
that leaves the repository from each of them is left alone. `CHANGELOG.md` names paths as they were, and is read only
when `code-spans` names it.

Each entry of `data-paths` names JSON files with a pattern, the keys whose strings are paths, at any depth and as a
string or an array of strings, and the folder they are read from. A pattern that matches no file, and a file that is
not well-formed JSON, are findings too.

## Xcode projects

For each Xcode project, scheme and test plan among the files, XCodeLint asks the command-line tools of the selected
Xcode, through `xcrun`: `xcodebuild -list` whether the project can be read and what targets it has,
`xcodebuild -showBuildSettings` the build settings of each target, and `swift package dump-package` the products of
each local package. A project in Xcode 27's format, `project.xcproj`, is also read for the files each target builds:
the files of each synchronized folder, less its exceptions, with an opaque folder or a bundle such as an asset
catalogue as one item, and the files named with a target and a build phase.

| Finding | Means |
| --- | --- |
| Xcode cannot read the project | `xcodebuild -list` failed, with the reason Xcode gives; the rest of the project is still read |
| names a path, which is not there | a file, folder or local package the project names is missing, or a local package has no `Package.swift` |
| links a package product that none of its packages has | a target links a product no local package declares, in a project without remote packages |
| compiles another file of this name | two source files of a target share a name, as two `World.swift` in different folders |
| copies another file to this name | two files land on the same name in the product's resources |
| copies this document or script into its product | a Markdown file or a script is a resource of a target that is not a test bundle |
| copies its own Info.plist into its product | the file of `INFOPLIST_FILE` is also a resource of the target |
| names the Info.plist, which is not there | the file of `INFOPLIST_FILE` is missing |
| names the app icon, and none of its files is it | the target has no `<name>.icon` and no asset catalogue with `<name>.appiconset` for `ASSETCATALOG_COMPILER_APPICON_NAME` |
| builds from a folder that holds this package | a `Package.swift` is among a target's files, so the package's sources build into the target |
| names the test plan, the container or the target, which is not there | a scheme or test plan names a file, a project or a target that is missing |

A project in the older format, `project.pbxproj`, is read through `xcodebuild` alone: its Info.plist and app icon
are looked for among all the files. Where `xcodebuild` is not found, XCodeLint says so and leaves out what needs it.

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
| `xcodebuild` | whether to ask Xcode's command-line tools about the projects | `true` |
| `code-spans` | the Markdown files whose code spans are read for paths, as prefixes; `[]` reads none | every Markdown file but `CHANGELOG.md` |
| `path-roots` | the folders that a path in a code span may also be read from | none |
| `data-paths` | the JSON files that hold paths: in each entry, `files`, a pattern; `keys`, the keys whose strings are paths; and `root`, the folder they are read from, which may be left out for the root | none |

In `skip`, `sources`, `code-spans` and the `files` of `data-paths`, a path component that is `*` stands for any one
component, as in `Packages/*/Sources/`; in `path-roots`, it stands for each folder that fills it, so that
`App/Modules/*` is the folder of each module. An unknown key, or a value of the wrong kind, stops the lint with exit
status 2.

```json
{
  "required": ["LICENSE", "README.md", "CHANGELOG.md", ".gitignore"],
  "licence": { "file": "LICENSE", "name": "MIT", "declared-in": "README.md" },
  "skip": ["archive/"],
  "docs": ["README.md", "docs/"],
  "sources": ["Sources/"],
  "path-roots": ["App/Modules", "App/Modules/*"],
  "data-paths": [{ "files": "App/Modules/*/Resources/rounds.json", "keys": ["sources"], "root": "App/Modules" }]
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
  rev: v0.3.0
  hooks:
    - id: xcodelint
      args: [--settings, Configuration/xcodelint.json]
```

The root defaults to the current folder, and `args` may be left out when the settings are in `.xcodelint.json`.

## Licence

Licence: MIT. The text is in [LICENSE](LICENSE).
