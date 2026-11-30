const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const page = vm.createContext({});
page.window = page;
function load(name) {
  vm.runInContext(fs.readFileSync("Resources/" + name + ".js", "utf8"), page);
}
load("Vendor/markdown-it.min");
load("Vendor/markdown-it-footnote.min");
load("markdown");
const md = vm.runInContext("md", page);
assert.equal(page.temml, undefined);
assert.equal(page.hljs, undefined);
assert.match(md.render("- [X] finished"), /type="checkbox" disabled[^>]* checked/);
assert.doesNotMatch(md.render("- [ ] waiting"), / checked/);
assert.doesNotMatch(md.render("- \\[x] literal"), /checkbox/);
assert.match(md.render("https://example.com"), /href="https:\/\/example.com"/);
for (const kind of ["NOTE", "TIP", "IMPORTANT", "WARNING", "CAUTION"]) {
  const html = md.render("> [!" + kind + "]\n> Read **this**.");
  assert.ok(html.includes("alert-" + kind.toLowerCase()) && html.includes("<strong>this</strong>"));
}
assert.doesNotMatch(md.render("> `[!TIP]`\n> text"), /alert-title/);
const footnotes = md.render("Twice[^a], again[^a].\n\n[^a]: *Footnote*.");
for (const value of ['href="#fn1"', 'href="#fnref1"', 'href="#fnref1:1"', "<em>Footnote</em>"]) assert.ok(footnotes.includes(value));
assert.match(md.render("Costs $5 and $10. Try $x_i^2$."), /Costs \$5 and \$10\. Try <span class="formula">x_i\^2</);
assert.match(md.render("$$x$$ trailing text"), /class="formula display">x<\/span> trailing text/);
assert.match(md.render("Intro\n$$\n\\frac{1}{2}\n$$\nAfter"), /<span class="formula display">\\frac\{1\}\{2\}<\/span><p>After/);
assert.doesNotMatch(md.render("`$x$` and \\$10\n\n```js\nconst x = '$y$';\n```"), /class="formula/);
assert.match(md.render("$a<b$"), /a&lt;b/);
assert.match(md.render("$$\nunfinished\n\n# Still a heading"), /<h1>Still a heading/);
load("Vendor/temml.min");
assert.match(page.temml.renderToString("\\frac{x^2}{2}"), /<mfrac>/);
load("Vendor/highlight.min");
assert.ok(page.hljs.listLanguages().includes("swift"));
assert.match(page.hljs.highlight("let value = 42", {language: "swift"}).value, /class="hljs-keyword"/);
console.log("Task lists, links, alerts, footnotes, math boundaries and highlighting passed.");
