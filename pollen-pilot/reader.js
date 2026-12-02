(() => {
  "use strict";
  const entries = window.BOOK_CHAPTERS;
  if (!Array.isArray(entries)) return;
  const config = window.BOOK_CONFIG || {};
  const chapterPage = document.body.dataset.chapter === "true";
  const prefix = document.body.dataset.root ?? (chapterPage ? "../" : "");
  const current = document.body.dataset.slug ?? (chapterPage ? decodeURIComponent(location.pathname.split("/").pop()).replace(/\.html$/, "") : "");
  const bookTitle = config.title || "AI \u65f6\u4ee3\u7684\u57fa\u672c\u529f";
  const storageKey = config.id || "fundamentals";
  const repository = config.repository || "turlamai/fundamentals";
  const index = entries.findIndex(e => e.slug === current);
  function link(entry, label) {
    const a = document.createElement("a");
    a.href = prefix + entry.url;
    a.textContent = label || entry.title;
    if (entry.slug === current) a.setAttribute("aria-current", "page");
    return a;
  }
  const toc = document.querySelector("#book-toc");
  const search = document.querySelector("#book-search");
  const count = document.querySelector("#book-count");
  function render() {
    const q = (search?.value || "").trim().toLocaleLowerCase();
    const matches = entries.filter(e => !q || (e.title + "\n" + e.text).toLocaleLowerCase().includes(q));
    const list = document.createElement("ol");
    for (const entry of matches) {
      const item = document.createElement("li");
      item.append(link(entry));
      if (q) {
        const at = entry.text.toLocaleLowerCase().indexOf(q);
        if (at >= 0) {
          const snippet = document.createElement("small");
          snippet.textContent = entry.text.slice(Math.max(0, at - 30), at + q.length + 50);
          item.append(snippet);
        }
      }
      list.append(item);
    }
    toc?.replaceChildren(list);
    if (count) count.textContent = matches.length + " \u4e2a\u7ae0\u8282";
  }
  search?.addEventListener("input", render);
  render();
  const nav = document.querySelector("#chapter-nav");
  if (nav && index >= 0) {
    if (index > 0) nav.append(link(entries[index - 1], "\u2190 " + entries[index - 1].title));
    const home = document.createElement("a");
    home.href = prefix + "index.html";
    home.textContent = "\u8fd4\u56de\u76ee\u5f55";
    nav.append(home);
    if (index + 1 < entries.length) nav.append(link(entries[index + 1], entries[index + 1].title + " \u2192"));
    document.title = entries[index].title + " \u00b7 " + bookTitle;
  }
  document.addEventListener("keydown", event => {
    if (event.isComposing || event.altKey || event.target?.closest?.("input,textarea,select,button,[contenteditable]")) return;
    if (event.key === "/" || ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k")) {
      event.preventDefault(); if (search) { const panel = search.closest("details"); if (panel) panel.open = true; search.focus(); }
    }
  });
  const get = key => { try { return localStorage.getItem(storageKey + ":" + key); } catch { return null; } };
  const save = (key, value) => { try { localStorage.setItem(storageKey + ":" + key, value); } catch {} };
  const settings = document.createElement("section");
  settings.className = "reader-settings";
  settings.setAttribute("aria-label", "\u9605\u8bfb\u8bbe\u7f6e");
  function setting(label, key, options, fallback) {
    const wrapper = document.createElement("label");
    wrapper.textContent = label + " ";
    const select = document.createElement("select");
    for (const [value, title] of options) {
      const option = document.createElement("option");
      option.value = value; option.textContent = title; select.append(option);
    }
    const stored = get(key);
    select.value = options.some(([value]) => value === stored) ? stored : fallback;
    function apply() { document.documentElement.dataset[key] = select.value; save(key, select.value); }
    select.addEventListener("change", apply); apply();
    wrapper.append(select); settings.append(wrapper);
  }
  setting("\u4e3b\u9898", "theme", [["auto","\u8ddf\u968f\u7cfb\u7edf"],["light","\u6d45\u8272"],["dark","\u6df1\u8272"]], "auto");
  setting("\u5b57\u53f7", "size", [["normal","\u6807\u51c6"],["large","\u5927"],["xlarge","\u7279\u5927"]], "normal");
  const brand = document.createElement("a");
  brand.className = "reader-brand";
  brand.href = prefix + "index.html";
  brand.textContent = bookTitle;
  settings.prepend(brand);
  if (search) {
    const directory = search.closest("details");
    const label = document.querySelector('label[for="book-search"]');
    const searchGroup = document.createElement("div");
    searchGroup.className = "reader-search";
    if (label) searchGroup.append(label);
    search.placeholder = "搜索全书";
    searchGroup.append(search);
    brand.after(searchGroup);
    if (directory) {
      directory.classList.add("reader-directory");
      const summary = directory.querySelector("summary");
      if (summary) summary.textContent = "全书目录";
      document.querySelector("main")?.before(directory);
    }
    const volumes = document.querySelector('nav[aria-label="分卷目录"]');
    search.addEventListener("input", () => {
      if (directory && search.value.trim()) directory.open = true;
      if (volumes) volumes.hidden = Boolean(search.value.trim());
    });
    search.addEventListener("keydown", event => {
      if (event.key === "Enter" && search.value.trim()) {
        event.preventDefault();
        toc?.querySelector("a")?.focus();
      }
    });
  }
  document.body.prepend(settings);
  if (index >= 0) {
    const progress = document.createElement("progress");
    progress.className = "reading-progress";
    progress.max = 100;
    progress.setAttribute("aria-label", "\u9605\u8bfb\u8fdb\u5ea6");
    document.body.prepend(progress);
    save("last", current);
    const positionKey = "position:" + current;
    const old = Number(get(positionKey));
    if (!location.hash && old > 0) requestAnimationFrame(() => window.scrollTo(0, old));
    function updateProgress() {
      const range = document.documentElement.scrollHeight - innerHeight;
      progress.value = range > 0 ? Math.min(100, Math.max(0, scrollY / range * 100)) : 100;
      save(positionKey, String(scrollY));
    }
    window.addEventListener("scroll", updateProgress, {passive:true});
    window.addEventListener("resize", updateProgress);
    requestAnimationFrame(updateProgress);
  } else {
    const last = entries.find(e => e.slug === get("last"));
    if (last) {
      const resume = link(last, "\u7ee7\u7eed\u9605\u8bfb\uff1a" + last.title);
      resume.id = "book-resume";
      settings.append(resume);
    }
  }
  // A conservative, lossless lexer for Scheme-family fenced code blocks.
  function highlightScheme(code) {
    const source = code.textContent;
    const token = /;[^\r\n]*|"(?:\\[\s\S]|[^"\\])*"|#(?:lang|t|f)\b|[()[\]{}]|[^\s()[\]{}";]+|\s+|./gu;
    const keywords = new Set(["define","define-values","define-syntax","define-syntax-rule","lambda","\u03bb","let","let*","letrec","let-values","if","cond","case","match","begin","begin0","set!","quote","quasiquote","require","provide","module","module+","struct","for","for/list","for/fold","when","unless","and","or","syntax-rules","syntax-case","class","new","send"]);
    const fragment = document.createDocumentFragment();
    for (const match of source.matchAll(token)) {
      const value = match[0];
      let kind = value.startsWith(";") ? "comment" :
        value.startsWith('"') ? "string" :
        keywords.has(value) || value === "#lang" ? "keyword" :
        /^(?:#[tf]|[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)$/.test(value) ? "literal" : "";
      if (!kind) { fragment.append(document.createTextNode(value)); continue; }
      const span = document.createElement("span");
      span.className = "syntax-" + kind;
      span.textContent = value;
      fragment.append(span);
    }
    if (fragment.textContent === source) code.replaceChildren(fragment);
  }
  for (const code of document.querySelectorAll("pre > code")) {
    const language = (code.className + " " + code.parentElement.className).toLowerCase();
    if (/(?:^|[\s-])(?:racket|scheme|r5rs|r6rs|r7rs)(?:\s|$)/.test(language) || /^\s*#lang\s+racket\b/.test(code.textContent)) highlightScheme(code);
  }

  for (const code of document.querySelectorAll("pre > code")) {
    const button = document.createElement("button");
    button.type = "button";
    button.textContent = "\u590d\u5236\u4ee3\u7801";
    button.className = "copy-code";
    button.addEventListener("click", async () => {
      try { await navigator.clipboard.writeText(code.textContent); button.textContent = "\u5df2\u590d\u5236"; }
      catch { button.textContent = "\u590d\u5236\u5931\u8d25\uff0c\u8bf7\u624b\u52a8\u9009\u62e9"; }
    });
    code.parentElement.before(button);
  }

  if (index >= 0) {
    const feedback = document.createElement("section");
    feedback.className = "book-feedback";
    const heading = document.createElement("h2");
    heading.textContent = "\u8bfb\u8005\u53cd\u9988";
    feedback.append(heading);
    function report(selection = "") {
      const params = new URLSearchParams({
        title: "\u52d8\u8bef\uff1a" + entries[index].title,
        body: "\u7ae0\u8282\uff1a" + entries[index].title + "\n\u8def\u5f84\uff1a" + entries[index].url + "\n" +
          (selection ? "\n\u539f\u6587\u6458\u5f55\uff1a\n" + selection.slice(0, 1500) + "\n" : "") +
          "\n\u95ee\u9898\u63cf\u8ff0\uff1a\n\n\u5efa\u8bae\u4fee\u6539\uff1a\n"
      });
      return "https://github.com/" + repository + "/issues/new?" + params.toString();
    }
    const issue = document.createElement("a");
    issue.href = report();
    issue.textContent = "\u53cd\u9988\u672c\u7ae0\u95ee\u9898";
    const edit = document.createElement("a");
    edit.href = "https://github.com/" + repository + "/edit/" + (config.branch || "main") + "/" + (entries[index].source || "chapters/" + encodeURIComponent(current) + ".md");
    edit.textContent = "\u7f16\u8f91\u672c\u7ae0";
    const selected = document.createElement("a");
    selected.hidden = true;
    selected.textContent = "\u53cd\u9988\u9009\u4e2d\u7684\u6587\u5b57";
    feedback.append(issue, edit, selected);
    nav?.before(feedback);
    document.addEventListener("selectionchange", () => {
      const selection = window.getSelection();
      const text = selection?.toString().trim() || "";
      const main = document.querySelector("main");
      const inside = main?.contains(selection?.anchorNode) && main?.contains(selection?.focusNode);
      selected.hidden = !inside || !text;
      if (!selected.hidden) selected.href = report(text);
    });
  }
  document.addEventListener("keydown", event => {
    if (index < 0 || event.defaultPrevented || event.isComposing || event.ctrlKey || event.metaKey || event.altKey || event.shiftKey ||
        event.target?.closest?.("a,input,textarea,select,button,[contenteditable]") || window.getSelection()?.toString()) return;
    const next = event.key === "ArrowLeft" ? index - 1 : event.key === "ArrowRight" ? index + 1 : -1;
    if (next >= 0 && next < entries.length && ["ArrowLeft","ArrowRight"].includes(event.key)) {
      event.preventDefault();
      location.href = prefix + entries[next].url;
    }
  });

})();
