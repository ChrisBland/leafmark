# Leafmark

A native, read-only Markdown reader for macOS 14 or later. Open **build/Leafmark.app**, then choose **Open Markdown…** or drop a document onto the welcome window.

## Reading

| Shortcut | Action |
| --- | --- |
| ⌘O | Open one or more Markdown files |
| ⌘1 | Preview the formatted document |
| ⌘2 | Read and copy the raw Markdown |
| ⌘3 | Show a unified diff against the last committed Git version |
| ⌘F | Find text in Preview, Raw, or Diff |
| ⌘G / ⇧⌘G | Find the next or previous match |
| ⌘J | Jump to a heading in Preview |
| ⌘R | Reload the current file from disk |

In Diff, **Compare with File…** uses another document as the earlier version. **Use Git HEAD** switches back to the repository baseline. Saving the open document in another editor refreshes the current view and keeps your reading position where possible. A selected comparison file also refreshes Diff when it changes. Git comparison requires Git to be available through macOS Command Line Tools.

Preview supports read-only task lists, tables, clickable URLs, GitHub alerts, footnotes with return links, and relative images within the document folder. Language-labeled code fences get syntax highlighting for 36 bundled languages. Mermaid fences render diagrams. Write inline TeX as `$x^2$`, or use `$$` delimiters or a `math` fence for display equations. All rendering works offline. Remote images display their alternative text. **Help → Leafmark Guide** opens a working example.

## Use as the default

Move **Leafmark.app** to Applications if you want to keep it there. Launch that copy, then choose **Leafmark → Make Default Markdown Reader…** and confirm any macOS prompt. You can also select a Markdown file in Finder, press **⌘I**, choose Leafmark under **Open with**, and click **Change All…**.

## Build and test

With Xcode Command Line Tools installed, run `make` to build an optimized, ad-hoc-signed app for this Mac's processor. Run `make run` to launch it. With Node.js installed, `make test` checks decoding, comparisons, file monitoring, and Markdown rendering.

Raw and Diff use AppKit text views. Preview uses the system WebKit and loads Mermaid, Temml, and highlight.js on demand when their content appears. Documents over 1 MiB open in Raw to avoid building a large preview on launch. You can switch to Preview at any time.

The bundled libraries are markdown-it 14.3.3, markdown-it-footnote 3.0.3, Mermaid 11.17.2, highlight.js 11.11.1, and Temml 0.14.0. Their license notices are in `Resources/Vendor`.
