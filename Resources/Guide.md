# Reading with Leafmark

Open a Markdown file with **⌘O**, or drop it onto the Leafmark icon in your Dock. Each file opens in its own window.

## Three ways to read

| View | Shortcut | What you see |
| --- | --- | --- |
| Preview | ⌘1 | The formatted document, including diagrams |
| Raw | ⌘2 | The original Markdown, ready to select and copy |
| Diff | ⌘3 | Lines added or removed since the Git HEAD version |

Use **Compare with File…** in Diff to choose an earlier copy. The chosen file is the baseline. Edits saved in another app appear automatically. Press **⌘F** to search any view, **⌘G** for the next match, or **⌘J** for the heading menu in Preview.

## Diagrams

A fenced code block labeled `mermaid` renders as a diagram. Switch to Raw to see the notation for this one.

```mermaid
flowchart LR
    A[Markdown file] --> B[Preview]
    A --> C[Raw]
    A --> D[Diff]
```

## Markdown in practice

- [x] Read the draft.
- [ ] Review the equations.

> [!TIP]
> A bare URL such as https://commonmark.org becomes a clickable link. Footnotes include a link back to the passage.[^notes]

A fence labeled with a language highlights its code. For example, this is Swift.

```swift
let squares = (1...5).map { $0 * $0 }
```

Write short equations inline, like $a^2 + b^2 = c^2$. Use double dollar signs for display equations.

$$
\sum_{i=1}^{n} i = \frac{n(n+1)}{2}
$$

[^notes]: You can reference the same footnote more than once.

## Open from Finder

Choose **Leafmark → Make Default Markdown Reader…** to associate Markdown files with Leafmark. macOS may ask you to confirm.
