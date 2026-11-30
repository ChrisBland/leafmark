"use strict";

const md = window.markdownit({ html: false, linkify: true })
  .use(window.markdownitFootnote);

// Stop at the first unescaped dollar so currency cannot consume a later formula.
const inlineTex = /\$(?![\s$])((?:\\[^\n]|[^\\$\n])+)\$(?![\d$])/y;
md.inline.ruler.after("escape", "tex", (state, silent) => {
  const start = state.pos, src = state.src;
  if (src[start] !== "$") return false;
  const display = src.startsWith("$$", start);
  let end, content;
  if (display) {
    const close = src.indexOf("$$", start + 2);
    if (close < 0 || close === start + 2) return false;
    end = close + 2;
    content = src.slice(start + 2, close);
  } else {
    inlineTex.lastIndex = start;
    const match = inlineTex.exec(src);
    if (!match || /\s$/.test(match[1])) return false;
    end = inlineTex.lastIndex;
    content = match[1];
    if (content.length > 2 && content.startsWith("`") && content.endsWith("`")) content = content.slice(1, -1);
  }
  if (end > state.posMax) return false;
  if (!silent) state.push(display ? "tex_display" : "tex_inline", "", 0).content = content;
  state.pos = end;
  return true;
});

// A display block must close on its own line, or end the line on which it opened.
md.block.ruler.before("fence", "tex_block", (state, start, end, silent) => {
  const lineAt = n => state.src.slice(state.bMarks[n] + state.tShift[n], state.eMarks[n]).trimEnd();
  const first = lineAt(start);
  if (!first.startsWith("$$")) return false;
  let last = start;
  const opening = first.slice(2);
  const close = opening.indexOf("$$");
  if (close >= 0 && close !== opening.length - 2) return false;
  if (close < 0) {
    while (++last < end) {
      if (state.sCount[last] < state.blkIndent && lineAt(last)) return false;
      if (lineAt(last).endsWith("$$")) break;
    }
    if (last === end) return false;
  }
  if (silent) return true;
  const token = state.push("tex_display", "", 0);
  token.content = state.getLines(start, last + 1, state.blkIndent, false).trim().slice(2, -2).trim();
  token.map = [start, last + 1];
  state.line = last + 1;
  return true;
}, { alt: ["paragraph", "reference", "blockquote", "list"] });

md.renderer.rules.tex_inline = (tokens, i) => '<span class="formula">' + md.utils.escapeHtml(tokens[i].content) + '</span>';
md.renderer.rules.tex_display = (tokens, i) => '<span class="formula display">' + md.utils.escapeHtml(tokens[i].content) + '</span>';

md.core.ruler.after("inline", "reading-markers", state => {
  const tokens = state.tokens;
  for (let i = 2; i < tokens.length; i++) {
    const token = tokens[i], container = tokens[i - 2];
    if (token.type !== "inline" || tokens[i - 1].type !== "paragraph_open") continue;
    const first = token.children[0];
    if (first?.type !== "text") continue;
    if (container.type === "list_item_open") {
      const task = /^\[([ xX])\](?=\s|$)/.exec(token.content);
      if (!task) continue;
      first.content = first.content.slice(3);
      container.attrJoin("class", "task-item");
      const checkbox = new state.Token("html_inline", "", 0);
      checkbox.content = '<input type="checkbox" disabled aria-label="Task"' + (task[1] === " " ? "" : " checked") + '>';
      token.children.unshift(checkbox);
    } else if (container.type === "blockquote_open") {
      const alert = /^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\][ \t]*(?:\n|$)/i.exec(token.content);
      if (!alert) continue;
      const kind = alert[1].toLowerCase();
      container.attrJoin("class", "alert alert-" + kind);
      first.type = "html_inline";
      first.content = '<strong class="alert-title">' + kind[0].toUpperCase() + kind.slice(1) + '</strong>';
      if (["softbreak", "hardbreak"].includes(token.children[1]?.type)) token.children.splice(1, 1);
    }
  }
});
