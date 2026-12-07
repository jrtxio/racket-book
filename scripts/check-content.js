const fs = require('fs');
const path = require('path');

const ROOT = process.cwd();
const CONTENT = path.join(ROOT, 'content');

function fail(message) {
  console.error(`[content-check] ${message}`);
  process.exitCode = 1;
}

function chapterTitle(file) {
  const text = fs.readFileSync(file, 'utf8');
  const m = text.match(/^#\s+(.+)$/m);
  return m ? m[1].trim() : null;
}

const main = [];
const volumeRanges = [[1, 5], [6, 13], [14, 22], [23, 26], [27, 34], [35, 42], [43, 60]];
for (let part = 1; part <= volumeRanges.length; part += 1) {
  const dir = path.join(CONTENT, `part-${part}`);
  for (const name of fs.readdirSync(dir).filter(n => /\.mdx?$/.test(n))) {
    const slug = name.replace(/\.mdx?$/, '');
    const [first, last] = volumeRanges[part - 1];
    const number = Number(slug);
    if (!/^[1-9]\d*$/.test(slug) || number < first || number > last) {
      fail(`part-${part}: invalid chapter filename ${name}; expected ${first}–${last}`);
    }
    main.push({
      part: `part-${part}`,
      slug,
      number: Number(slug),
      title: chapterTitle(path.join(dir, name)),
    });
  }
}
main.sort((a, b) => a.number - b.number);

const appendixDir = path.join(CONTENT, 'appendix');
const appendix = fs.readdirSync(appendixDir)
  .filter(n => /\.mdx?$/.test(n))
  .map(name => {
    const slug = name.replace(/\.mdx?$/, '');
    return {
      part: 'appendix',
      slug,
      number: Number(slug),
      title: chapterTitle(path.join(appendixDir, name)),
    };
  })
  .sort((a, b) => a.number - b.number);

if (!fs.existsSync(path.join(CONTENT, 'preface.mdx')) || !chapterTitle(path.join(CONTENT, 'preface.mdx'))) {
  fail('missing preface or its H1 title');
}
if (new Set(main.map(ch => ch.number)).size !== main.length) fail('duplicate chapter number');
if (new Set(appendix.map(ch => ch.number)).size !== appendix.length) fail('duplicate appendix number');
for (const ch of appendix) {
  if (!/^[1-6]$/.test(ch.slug)) fail(`invalid appendix filename ${ch.slug}`);
}
if (main.length !== 60) fail(`expected 60 main chapters, found ${main.length}`);
if (appendix.length !== 6) fail(`expected 6 appendix articles, found ${appendix.length}`);

for (let i = 1; i <= 60; i += 1) {
  if (!main.some(ch => ch.number === i)) fail(`missing main chapter ${i}`);
}
for (let i = 1; i <= 6; i += 1) {
  if (!appendix.some(ch => ch.number === i)) fail(`missing appendix article ${i}`);
}
for (const ch of [...main, ...appendix]) {
  if (!ch.title) fail(`missing H1 title in ${ch.part}/${ch.slug}`);
}

function parseReadmeChapterRows(filename) {
  const text = fs.readFileSync(path.join(ROOT, filename), 'utf8');
  const rows = new Map();
  const appendixHeading = text.search(/^### (?:Appendix \(附录\)|附录)\s*$/m);
  const mainText = appendixHeading < 0 ? text : text.slice(0, appendixHeading);
  for (const match of mainText.matchAll(/^\|\s*(\d+)\s*\|\s*(.*?)\s*\|\s*$/gm)) {
    const n = Number(match[1]);
    if (rows.has(n)) fail(`${filename}: duplicate chapter row ${n}`);
    rows.set(n, match[2].trim());
  }
  if (JSON.stringify([...rows.keys()]) !== JSON.stringify(main.map(ch => ch.number))) {
    fail(`${filename}: main chapter numbers/order differ from manuscript`);
  }
  return { text, rows };
}

for (const filename of ['README.md', 'README.zh-CN.md']) {
  const { text, rows } = parseReadmeChapterRows(filename);
  if (!text.includes('60 chapters') && filename === 'README.md') {
    fail(`${filename}: missing 60 chapter summary`);
  }
  if (!text.includes('appendix (6 articles)') && filename === 'README.md') {
    fail(`${filename}: appendix count is not 6`);
  }

  const appendixHeading = text.search(/^### (?:Appendix \(附录\)|附录)\s*$/m);
  if (appendixHeading === -1) {
    fail(`${filename}: missing appendix section`);
  } else {
    const appendixText = text.slice(appendixHeading).split(/\n## /)[0];
    const appendixRows = new Map();
    for (const match of appendixText.matchAll(/^\|\s*(\d+)\s*\|\s*(.*?)\s*\|\s*$/gm)) {
      const n = Number(match[1]);
      if (appendixRows.has(n)) fail(`${filename}: duplicate appendix row ${n}`);
      appendixRows.set(n, match[2].trim());
    }
    if (JSON.stringify([...appendixRows.keys()]) !== JSON.stringify(appendix.map(ch => ch.number))) {
      fail(`${filename}: appendix numbers/order differ from manuscript`);
    }
    for (const ch of appendix) {
      if (appendixRows.get(ch.number) !== ch.title) {
        fail(`${filename}: appendix ${ch.number} title mismatch: README=${JSON.stringify(appendixRows.get(ch.number))} content=${JSON.stringify(ch.title)}`);
      }
    }
  }

  for (const ch of main) {
    const got = rows.get(ch.number);
    if (got !== ch.title) {
      fail(`${filename}: chapter ${ch.number} title mismatch: README=${JSON.stringify(got)} content=${JSON.stringify(ch.title)}`);
    }
  }
}

// Verify the thematic reading map without moving canonical chapter files.
const groups = JSON.parse(fs.readFileSync(path.join(ROOT, 'pollen-pilot', 'learning-paths.json'), 'utf8'));
const assigned = groups.flatMap(g => g.topics.flatMap(t => t.chapters));
if (groups.length !== 5 || JSON.stringify(assigned.slice().sort((a,b) => a-b)) !== JSON.stringify(main.map(ch => ch.number))) {
  fail('learning map must assign every main chapter exactly once to five areas');
}
for (const [index, group] of groups.entries()) {
  const ranges = group.topics.map(t => {
    const a = t.chapters[0], b = t.chapters.at(-1);
    return a === b ? String(a) : a + '–' + b;
  });
  for (const [name, title, rangesText] of [
    ['README.md', group.title_en, ranges.join(', ')],
    ['README.zh-CN.md', group.title, ranges.join('、')]
  ]) {
    const row = '| ' + (index + 1) + '. ' + title + ' | ' + rangesText + ' |';
    if (!fs.readFileSync(path.join(ROOT, name), 'utf8').includes(row))
      fail(name + ': learning map row differs: ' + title);
  }
}
// Retired framework names may remain in historical anchor compatibility data,
// not in the published manuscript or the two reader-facing README files.
for (const file of [path.join(ROOT, 'README.md'), path.join(ROOT, 'README.zh-CN.md'), ...walk(CONTENT)]) {
  if (/gui-easy|racket\/gui\/easy/i.test(fs.readFileSync(file, 'utf8')))
    fail(path.relative(ROOT, file) + ': retired GUI tutorial reference');
}

const validRoutes = new Set([
  ...main.map(ch => `/book/${ch.part}/chapter/${ch.slug}`),
  ...appendix.map(ch => `/book/appendix/chapter/${ch.slug}`),
]);

function walk(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...walk(p));
    else if (/\.(md|mdx)$/.test(entry.name)) out.push(p);
  }
  return out;
}

const imageRoot = path.join(ROOT, 'public', 'images');
const referencedImages = new Set();

for (const file of walk(CONTENT)) {
  const text = fs.readFileSync(file, 'utf8');
  for (const m of text.matchAll(/!\[([^\]\n]*)\]\(\/images\/([^\s)]+)\)/g)) {
    referencedImages.add(m[2]);
    const asset = path.resolve(imageRoot, m[2]);
    if (!asset.startsWith(path.join(ROOT, 'public', 'images') + path.sep) ||
        !fs.existsSync(asset) || !fs.statSync(asset).isFile()) {
      fail(`${path.relative(ROOT, file)}: missing image /images/${m[2]}`);
    }
    if (!m[1].trim()) fail(`${path.relative(ROOT, file)}: empty image alt text`);
  }
  for (const m of text.matchAll(/\/book\/(part-\d+|appendix)\/chapter\/([^\s)"'#?]+)\/?/g)) {
    const route = `/book/${m[1]}/chapter/${m[2].replace(/\/$/, '')}`;
    if (!validRoutes.has(route)) {
      fail(`${path.relative(ROOT, file)}: broken internal chapter link ${route}`);
    }
  }
}

// Validate repository-relative reader/documentation entry links. Network URLs
// are deliberately not fetched here; their availability is a separate check.
for (const name of ['README.md', 'README.zh-CN.md', 'docs/READING.md', 'docs/READING.zh-CN.md']) {
  const file = path.join(ROOT, name);
  const prose = fs.readFileSync(file, 'utf8').replace(/^```[^\n]*\n[\s\S]*?^```[ \t]*$/gm, '');
  for (const m of prose.matchAll(/!?\[[^\]\n]*\]\(([^\s)]+)\)/g)) {
    const href = m[1];
    if (/^(?:[a-z][a-z\d+.-]*:|\/|#)/i.test(href)) continue;
    const target = path.resolve(path.dirname(file), href.split(/[?#]/)[0]);
    if (!target.startsWith(ROOT + path.sep) || !fs.existsSync(target)) {
      fail(`${name}: missing repository-relative target ${href}`);
    }
  }
}

const imageFiles = fs.readdirSync(imageRoot, { withFileTypes: true })
  .filter(entry => entry.isFile() && /\.(svg|png|jpe?g|webp|gif)$/i.test(entry.name))
  .map(entry => entry.name);
const unreferenced = imageFiles.filter(name => !referencedImages.has(name));
console.log('[content-check] images: ' + imageFiles.length + ' assets, ' +
  referencedImages.size + ' distinct Markdown image references');
for (const name of unreferenced) {
  // Report separately; an asset may still be referenced by MDX or site code.
  console.warn('[content-check] no Markdown image reference: ' + name);
}

if (!process.exitCode) {
  console.log(`[content-check] OK: ${main.length} chapters + ${appendix.length} appendix articles; README titles and internal chapter links are consistent.`);
}
