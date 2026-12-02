import { chromium } from 'playwright';
import assert from 'node:assert/strict';
import { mkdir } from 'node:fs/promises';
const browser = await chromium.launch({headless:true});
try {
  const page = await browser.newPage({viewport:{width:1280,height:800}});
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  // Load the real reader against a deterministic code fixture before testing the book.
  const sample = '#lang racket\n; comment\n(define x "a; b")\n(+ x 42)\n';
  await page.context().grantPermissions(['clipboard-read','clipboard-write']);
  await page.route('http://127.0.0.1:8765/__reader_fixture', route => route.fulfill({
    contentType:'text/html',
    body:'<!doctype html><html><body><main><pre><code class="language-racket"></code></pre></main><script>window.BOOK_CHAPTERS=[];document.querySelector("code").textContent='+JSON.stringify(sample)+';</script><script src="/reader.js"></script></body></html>'
  }));
  await page.goto('http://127.0.0.1:8765/__reader_fixture');
  assert.equal(await page.locator('pre code').textContent(), sample);
  for (const kind of ['comment','keyword','string','literal']) {
    assert.ok(await page.locator('pre code .syntax-'+kind).count() > 0, 'Missing '+kind+' highlight');
  }
  await page.locator('.copy-code').click();
  assert.equal(await page.evaluate(()=>navigator.clipboard.readText()), sample);
  await page.unroute('http://127.0.0.1:8765/__reader_fixture');
  await page.goto('http://127.0.0.1:8765/book/part-1/');
  assert.ok(await page.locator('main ol a').count() > 0);
  await page.goto('http://127.0.0.1:8765/');
  const links = page.locator('#book-toc a');
  await links.first().waitFor();
  assert.equal(await links.count(),64);
  assert.equal(await page.evaluate(()=>document.characterSet),'UTF-8');
  assert.deepEqual(await page.locator('.reader-settings select').first().locator('option').allTextContents(), ['跟随系统','浅色','深色']);
  assert.deepEqual(await page.locator('.reader-settings select').nth(1).locator('option').allTextContents(), ['标准','大','特大']);
  assert.equal(await page.locator('#book-count').textContent(), '64 个章节');
  assert.equal(await page.locator(".reader-search-trigger").count(), 1);
  const firstTitle = await links.first().innerText();
  await page.locator('.reader-search-trigger').click();
  await page.locator('#book-search').fill(firstTitle);
  assert.ok(await page.locator('.reader-results a').count() > 0);
  assert.equal(await links.count(), 64, 'Search must not filter directory');
  await page.keyboard.press('Escape');
  assert.equal(await page.locator('.reader-search-dialog').evaluate(el => el.open), false);
  await page.locator('.reader-settings select').first().selectOption('dark');
  assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
  await links.first().click();
  await page.locator('#chapter-nav a').first().waitFor();
  assert.equal(await page.locator('.reader-layout .reader-sidebar').count(), 1);
  assert.equal(await page.locator('.reader-layout .reader-outline').count(), 1);
  await page.keyboard.press('Control+k');
  await page.locator('#book-search').fill(firstTitle);
  assert.ok(await page.locator('.reader-results a').count() > 0);
  await page.keyboard.press('Escape');
  await page.locator('.reader-focus').click();
  assert.equal(await page.locator('.reader-sidebar').isVisible(), false);
  await page.locator('.reader-focus').click();
  await page.setViewportSize({width:390,height:844});
  await page.locator('.reader-menu').click();
  assert.equal(await page.locator('.reader-sidebar').isVisible(), true);
  await page.locator('.reader-sidebar-close').click();
  assert.equal(await page.locator('.reader-sidebar').isVisible(), false);
  await page.setViewportSize({width:1280,height:800});
  assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
  assert.ok(await page.locator('.book-feedback a').count() >= 2);
  assert.match(await page.locator('.book-feedback a').nth(1).getAttribute('href'), /turlamai\/racket-programming\/edit\/master\/content\/preface[.]mdx$/);
  await page.locator('.reader-settings select').nth(1).selectOption('large');
  assert.equal(await page.locator('html').getAttribute('data-size'),'large');
  await page.reload();
  assert.equal(await page.locator('html').getAttribute('data-size'),'large');
  assert.equal(await page.evaluate(()=>localStorage.getItem('racket-programming:last')), 'book/preface', 'Chapter must persist its identity before returning home');
  await page.goto('http://127.0.0.1:8765/');
  assert.equal(await page.evaluate(()=>localStorage.getItem('racket-programming:last')), 'book/preface', 'Home must preserve saved chapter');
  const resume = page.locator('#book-resume');
  await resume.waitFor({state:'visible'});
  assert.equal(await resume.getAttribute('href'), 'book/preface/');
  assert.ok((await resume.textContent()).trim().length > 0, 'Resume link must have a visible label');
  await resume.click();
  assert.equal(new URL(page.url()).pathname, '/book/preface/');
  await page.locator('#chapter-nav a').first().waitFor();
  await page.goto('http://127.0.0.1:8765/');
  await page.setViewportSize({width:390,height:844});
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth));
  assert.deepEqual(errors,[]);
  // Compare actual rendered code blocks against the original source index.
  // Preserve indentation and whitespace within each fenced block.
  const chapters = await page.evaluate(()=>window.BOOK_CHAPTERS);
  function fencedBlocks(source) {
    const blocks = [];
    let fence = null, lines = [];
    for (const line of source.replace(/\r\n/g, '\n').split('\n')) {
      if (!fence) {
        const open = line.match(/^ {0,3}(\x60{3,}|~{3,})(.*)$/);
        if (open) { fence = open[1]; lines = []; }
      } else {
        const close = line.match(/^ {0,3}(\x60{3,}|~{3,})[ \t]*$/);
        if (close && close[1][0] === fence[0] && close[1].length >= fence.length) {
          blocks.push(lines.join('\n')); fence = null;
        } else lines.push(line);
      }
    }
    assert.equal(fence, null, 'Unclosed source code fence');
    return blocks;
  }
  const normalize = text => text.replace(/\r\n/g, '\n').replace(/\n$/, '');
  const failures = [];
  for (const chapter of chapters) {
    await page.goto(new URL(chapter.url, 'http://127.0.0.1:8765/').href);
    const expected = fencedBlocks(chapter.text).map(normalize);
    const actual = (await page.locator('main pre code').allTextContents()).map(normalize);
    if (actual.length !== expected.length) {
      failures.push(chapter.slug + ': expected ' + expected.length + ' code blocks, got ' + actual.length);
      continue;
    }
    for (let i=0;i<expected.length;i++) {
      if (actual[i] !== expected[i]) failures.push(chapter.slug + ': code block ' + (i+1) + ' differs from source');
    }
  }
  assert.deepEqual(failures, [], 'Rendered code must preserve source text');
  await page.goto('http://127.0.0.1:8765/');
  console.log('Reader browser smoke and code fidelity checks passed');

  // Capture reproducible visual review evidence on both supported themes.
  await mkdir('visual-review', { recursive: true });
  const reviewRoutes = [{name:'home', url:'/'}, {name:'chapter', url:chapters[1].url}];
  for (const viewport of [{width:1280,height:800},{width:390,height:844}]) {
    await page.setViewportSize(viewport);
    for (const theme of ['light','dark']) {
      for (const route of reviewRoutes) {
        await page.goto(new URL(route.url,'http://127.0.0.1:8765/').href);
        await page.locator('.reader-settings select').first().selectOption(theme);
        await page.locator('.reader-settings select').nth(1).selectOption('normal').catch(async () => {
          const options = await page.locator('.reader-settings select').nth(1).locator('option').evaluateAll(os=>os.map(o=>o.value));
          await page.locator('.reader-settings select').nth(1).selectOption(options[0]);
        });
        assert.equal(await page.locator('html').getAttribute('data-theme'),theme);
        await page.evaluate(async()=>{await document.fonts.ready;});
        assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),route.name+' '+theme+' '+viewport.width+' overflow');
        await page.screenshot({path:'visual-review/'+route.name+'-'+viewport.width+'-'+theme+'.png',animations:'disabled'});
      }
    }
  }
  assert.deepEqual(errors,[]);
} finally { await browser.close(); }
