# Leafmark

Leafmark is a native, read-only Markdown reader for macOS 14 or later. Open a file to read the formatted page, inspect its source, or see what changed since the last Git commit. Save the file in your editor and Leafmark refreshes the open view.

![Leafmark Preview showing field recording notes, a Mermaid diagram from recorder to archive, and a pre-recording checklist](docs/screenshots/preview.jpg)

## Build and open your first file

On a Mac with Xcode Command Line Tools installed, run these commands in Terminal. To install the tools first, run `xcode-select --install`.

```sh
git clone https://github.com/ChrisBland/leafmark.git
cd leafmark
make
open -a "$PWD/build/Leafmark.app" docs/field-notes.md
```

**⌘1** shows the diagram and checklist in Preview. **⌘2** shows the Markdown that produced them. **⌘3** compares the file with Git HEAD. A fresh clone shows **No differences.** Change the sample rate in your editor and save to see the changed lines appear.

## Make Leafmark your default

Move `build/Leafmark.app` to Applications and launch that copy. Choose **Leafmark → Make Default Markdown Reader…** and confirm any prompt from macOS.

## What you can read

- **Documents** with tables, task lists, clickable URLs, GitHub alerts, footnotes, and local images.
- **Technical notes** with Mermaid diagrams, inline or display TeX, and syntax highlighting for 36 languages. The renderers ship with the app and load on demand.
- **Revisions** from Git HEAD or an earlier Markdown file you choose. Raw and Diff use native text views. Files over 1 MiB open in Raw first, and you can switch to Preview at any time.

## Documentation

- [User guide](docs/user-guide.md) — opening files, moving through a document, reading diffs, and keyboard shortcuts.
- [Field recording notes](docs/field-notes.md) — the Markdown file shown in the screenshots.
- [Development guide](docs/development.md) — build targets, tests, and where to change the app.
