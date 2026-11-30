# Using Leafmark

Press **⌘O** to open one or more Markdown files, or drop a file onto the welcome window or Dock icon. Each document gets its own window. To try the examples without choosing a file, select **Help → Leafmark Guide**.

## Read a rendered document

Choose **Preview** or press **⌘1**. Use the **Headings** menu (**⌘J**) to jump to a section. Footnote references take you to the note, and the return arrow takes you back to the reference.

Preview renders tables, read-only task lists, bare URLs, and GitHub alerts such as `> [!TIP]`. Label a code fence with a language such as `swift`, `python`, or `json` for syntax highlighting. Label it `mermaid` for a diagram. Write inline math as `$x^2$` and display math between `$$` delimiters or in a fence labeled `math`. See the [working example](field-notes.md).

Rendering works offline. For an image, put it beside the document or in a subfolder and use a relative path such as `![Recording setup](images/setup.jpg)`. Remote images display their alternative text. Raw HTML in a document appears as text.

## Inspect the source

Choose **Raw** or press **⌘2** to see and copy the original Markdown. The fence labeled `mermaid` below is the source for the signal-flow diagram in Preview. Files over 1 MiB open in this view automatically.

![Raw view of the field notes showing the Mermaid fence, task-list markers, TeX formula, and Swift code](screenshots/raw.jpg)

## Compare two versions

Open the **current** file first, then press **⌘3**. The footer identifies the earlier version on the left and the open file on the right.

- **Compare with the last commit.** For a tracked file, Leafmark uses the version at Git HEAD. This shows the net effect of staged and unstaged edits in one comparison. An unchanged file displays **No differences.** This option uses the Git supplied by Xcode Command Line Tools.
- **Compare with another file.** Click **Compare with File…** and choose the earlier copy. This also works outside a repository or before the file has a commit. Click **Use Git HEAD** to switch back.

A line starting with `-` was removed and a line starting with `+` was added. In this example, the recorder setting changed from 44.1 to 48 kHz, and the ambient recording doubled from 30 to 60 seconds.

![Diff against Git HEAD showing removed lines in red and added lines in green for the sample rate and recording duration](screenshots/diff.jpg)

Keep editing in your usual editor. Leafmark watches the open file and refreshes after a save, including when an editor replaces the file. In Diff, it also watches a comparison file you selected. Leafmark tries to keep the same passage visible. Press **⌘R** for a manual refresh, including after changing Git HEAD without editing the file.

## Find text

Press **⌘F** and type a phrase. Search works on the current view, so you can look for a rendered heading in Preview, Markdown punctuation in Raw, or a removed line in Diff. Use **⌘G** and **⇧⌘G** for the next and previous matches. Click **Done** to close the find bar.

## Open Markdown from Finder

Launch the copy of Leafmark you intend to keep and choose **Leafmark → Make Default Markdown Reader…**. You can also select a Markdown file in Finder, press **⌘I**, choose Leafmark under **Open with**, and click **Change All…**.

Leafmark opens `.md`, `.markdown`, `.mdown`, `.mkd`, `.mkdn`, and `.mdwn` files. Save them as UTF-8, or use UTF-16 with a byte-order mark.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Open files | ⌘O |
| Preview / Raw / Diff | ⌘1 / ⌘2 / ⌘3 |
| Find in the current view | ⌘F |
| Next / previous match | ⌘G / ⇧⌘G |
| Jump to a heading in Preview | ⌘J |
| Reload the open file | ⌘R |
| Close the window | ⌘W |
