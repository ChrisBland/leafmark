"use strict";

const article = document.querySelector("article");
const localBase = "leafmark-image://document/";
const scripts = new Map();
let renderID = 0;

function loadScript(name) {
  if (!scripts.has(name)) {
    scripts.set(name, new Promise((resolve, reject) => {
      const script = document.createElement("script");
      script.src = "Vendor/" + name;
      script.onload = resolve;
      script.onerror = () => { scripts.delete(name); reject(new Error("Could not load " + name)); };
      document.head.append(script);
    }));
  }
  return scripts.get(name);
}

function headings() {
  return article.querySelectorAll("h1,h2,h3,h4,h5,h6");
}

function readingPosition() {
  let heading;
  for (const item of headings()) {
    if (item.getBoundingClientRect().top > 1) break;
    heading = item;
  }
  const block = scrollY > 0 ? document.elementFromPoint(innerWidth / 2, 4)?.closest("p,li,tr,pre") : null;
  return { id: heading?.id, offset: heading?.getBoundingClientRect().top, y: scrollY,
    tag: block?.tagName, sample: block?.textContent?.slice(0, 128), top: block?.getBoundingClientRect().top };
}

function restorePosition(position) {
  const anchor = position.id && document.getElementById(position.id);
  let y = anchor ? scrollY + anchor.getBoundingClientRect().top - position.offset : position.y;
  if (position.sample) {
    let distance = Infinity, best = y;
    for (const block of article.getElementsByTagName(position.tag)) {
      if (!block.textContent.startsWith(position.sample)) continue;
      const target = scrollY + block.getBoundingClientRect().top - position.top;
      if (Math.abs(target - y) < distance) { best = target; distance = Math.abs(target - y); }
    }
    y = best;
  }
  scrollTo(0, y);
}

async function renderDocument(markdown) {
  const version = ++renderID;
  const position = readingPosition();
  article.innerHTML = md.render(markdown);
  const ids = new Set(Array.from(article.querySelectorAll("[id]"), element => element.id));
  const outline = [];
  for (const heading of headings()) {
    const title = heading.textContent.trim();
    const base = title.toLowerCase().replace(/[^\p{L}\p{N}_\s-]/gu, "").replace(/\s+/g, "-") || "section";
    let id = base, n = 1;
    while (ids.has(id)) id = base + "-" + n++;
    heading.id = id;
    ids.add(id);
    outline.push({ id, title, level: Number(heading.tagName[1]) });
  }
  for (const img of article.querySelectorAll("img")) {
    const src = img.getAttribute("src");
    try {
      const url = new URL(src, localBase);
      if (url.protocol === "leafmark-image:" && url.host === "document" && !src.startsWith("/")) img.src = localBase + "asset?path=" + encodeURIComponent(src);
      else if (!src.startsWith("data:image/")) img.replaceWith(document.createTextNode(img.alt || "Image"));
    } catch { img.replaceWith(document.createTextNode(img.alt)); }
  }
  restorePosition(position);
  const initialY = scrollY;
  await Promise.all([renderDiagrams(version), renderMath(), highlightCode()]);
  if (version !== renderID) return [];
  if (Math.abs(scrollY - initialY) < 1) restorePosition(position);
  return outline;
}

async function renderDiagrams(version) {
  const blocks = article.querySelectorAll("pre > code.language-mermaid");
  if (!blocks.length) return;
  let index = 0;
  for (const code of blocks) {
    const figure = document.createElement("figure");
    figure.setAttribute("aria-label", "Mermaid diagram");
    code.parentElement.before(figure);
    try {
      await loadScript("mermaid.min.js");
      if (!code.isConnected) return;
      mermaid.initialize({ startOnLoad: false, securityLevel: "strict",
        theme: matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "neutral",
        suppressErrorRendering: true, maxTextSize: 50000 });
      const { svg } = await mermaid.render("leafmarkDiagram" + version + "-" + ++index, code.textContent, figure);
      figure.innerHTML = svg;
      code.parentElement.remove();
    } catch {
      const caption = document.createElement("figcaption");
      caption.textContent = "This Mermaid diagram could not be rendered. Its source appears below.";
      figure.replaceChildren(caption);
    }
  }
}

async function renderMath() {
  const formulas = article.querySelectorAll(".formula, pre > code.language-math");
  if (!formulas.length) return;
  if (!document.querySelector("#math-styles")) {
    const style = document.createElement("link");
    style.id = "math-styles";
    style.rel = "stylesheet";
    style.href = "Vendor/Temml-Local.css";
    document.head.append(style);
  }
  try { await loadScript("temml.min.js"); } catch { return; }
  for (const formula of formulas) {
    if (!formula.isConnected) return;
    const fenced = formula.tagName === "CODE";
    const target = document.createElement("span");
    const display = fenced || formula.classList.contains("display");
    target.className = display ? "display-formula" : "inline-formula";
    try {
      temml.render(formula.textContent, target, { displayMode: display, trust: false, throwOnError: true, maxExpand: 1000 });
      (fenced ? formula.parentElement : formula).replaceWith(target);
    } catch {
      formula.classList.add("formula-error");
      formula.title = "This formula could not be rendered.";
    }
  }
}

async function highlightCode() {
  const blocks = article.querySelectorAll('pre > code[class^="language-"]:not(.language-mermaid):not(.language-math):not(.language-text):not(.language-plaintext)');
  if (!blocks.length) return;
  try { await loadScript("highlight.min.js"); } catch { return; }
  for (const code of blocks) {
    if (!code.isConnected) return;
    const lang = code.className.slice("language-".length);
    if (hljs.getLanguage(lang)) hljs.highlightElement(code);
  }
}

document.addEventListener("click", event => {
  const link = event.target.closest("a");
  if (!link || !event.isTrusted) return;
  event.preventDefault();
  const href = link.getAttribute("href") || link.getAttribute("xlink:href");
  if (!href) return;
  if (href.startsWith("#")) {
    try { document.getElementById(decodeURIComponent(href.slice(1)))?.scrollIntoView(); } catch {}
  } else {
    window.webkit.messageHandlers.openLink.postMessage(href);
  }
});
