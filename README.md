# Leafmark

Leafmark is a native, read-only Markdown reader for macOS 14 or later. Open a file to read the formatted page, inspect its source, or see what changed since the last Git commit. Save the file in your editor and Leafmark refreshes the open view.

![Leafmark Preview showing field recording notes, a Mermaid diagram from recorder to archive, and a pre-recording checklist](docs/screenshots/preview.jpg)

## Install on macOS

[Download Leafmark.dmg](https://github.com/ChrisBland/leafmark/releases/latest/download/Leafmark.dmg) for Apple silicon or Intel. Open the disk image, drag **Leafmark** into **Applications**, and launch it from there. If you built an earlier copy from source, install the release once to start receiving updates.

Leafmark checks for signed updates automatically. Choose **Leafmark → Check for Updates…** to check now, or toggle **Automatically Update Leafmark** in the same menu.

Releases use ad-hoc code signing and have no Apple notarization. macOS may block the first launch. [Apple’s guide to opening downloaded apps](https://support.apple.com/en-us/102445)

## Build and open the sample

On a Mac with Xcode Command Line Tools installed, run these commands in Terminal. To install the tools first, run `xcode-select --install`.

```sh
git clone https://github.com/ChrisBland/leafmark.git
cd leafmark
make
open -a "$PWD/build/Leafmark.app" docs/field-notes.md
```

**⌘1** shows the diagram and checklist in Preview. **⌘2** shows the Markdown that produced them. **⌘3** compares the file with Git HEAD. A fresh clone shows **No differences.** Change the sample rate in your editor and save to see the changed lines appear.

## Make Leafmark your default

Launch Leafmark from Applications, choose **Leafmark → Make Default Markdown Reader…**, and confirm the macOS prompt.

## What you can read

- **Documents** with tables, task lists, clickable URLs, GitHub alerts, footnotes, and local images.
- **Technical notes** with Mermaid diagrams, inline or display TeX, and syntax highlighting for 36 languages. The renderers ship with the app and load on demand.
- **Revisions** from Git HEAD or an earlier Markdown file you choose. Raw and Diff use native text views. Files over 1 MiB open in Raw first, and you can switch to Preview at any time.

## Documentation

- [User guide](docs/user-guide.md) — opening files, moving through a document, reading diffs, and keyboard shortcuts.
- [Field recording notes](docs/field-notes.md) — the Markdown file shown in the screenshots.
- [Development guide](docs/development.md) — build targets, tests, and where to change the app.
