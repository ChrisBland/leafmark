# Developing Leafmark

Leafmark builds from a Makefile using the Swift compiler in Xcode Command Line Tools. The build produces an optimized, ad-hoc-signed app for the current Mac’s processor. All preview libraries are checked into the repository, so the build works offline once the toolchain is installed.

## Build and test

Run the following commands from the repository root.

| Command | Result |
| --- | --- |
| `make` | Compile Swift, copy assets, and sign `build/Leafmark.app` |
| `make run` | Build and launch the app |
| `make test` | Run the Swift and JavaScript checks, then validate `Info.plist` |

The test target also requires Node.js on your path. The Swift checks cover document decoding, Git and file comparisons, and file monitoring across writes, replacements, deletion, and recreation. The JavaScript checks cover Markdown markers, math delimiters, and syntax highlighting.

To check the interface after a change, quit any running build, run `make`, and open the sample with `open -a "$PWD/build/Leafmark.app" docs/field-notes.md`. Switch between Preview and Raw to compare output and source. To check Diff without changing a tracked file, save an edited copy elsewhere, open that copy in Leafmark, and use **Compare with File…** to choose the original sample as its baseline.

## Where to make changes

| Area | Files |
| --- | --- |
| Finder file types, default handler, and menus | [Info.plist](../Info.plist), [App.swift](../Sources/App.swift) |
| Window, view switching, and native text | [ReaderWindow.swift](../Sources/ReaderWindow.swift), [FindBar.swift](../Sources/FindBar.swift), [TextPosition.swift](../Sources/TextPosition.swift) |
| Document decoding, diffs, and automatic reloads | [Document.swift](../Sources/Document.swift), [FileMonitor.swift](../Sources/FileMonitor.swift) |
| WebKit setup, link handling, and local images | [Preview.swift](../Sources/Preview.swift) |
| Markdown rules, preview rendering, and styles | [markdown.js](../Resources/markdown.js), [reader.js](../Resources/reader.js), [reader.css](../Resources/reader.css) |
| Examples available from the Help menu | [Guide.md](../Resources/Guide.md) |

Preview uses the system WebKit. Raw and Diff use AppKit. The bundled rendering libraries and their license notices live in [Resources/Vendor](../Resources/Vendor/).
