import { chromium } from 'playwright';
import assert from 'node:assert/strict';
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
  const firstTitle = await links.first().innerText();
  await page.locator('#book-search').fill(firstTitle);
  assert.ok(await links.count() > 0);
  await page.locator('#book-search').fill('');
  await page.locator('.reader-settings select').first().selectOption('dark');
  assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
  await links.first().click();
  await page.locator('#chapter-nav a').first().waitFor();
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
  console.log('Reader browser smoke checks passed');
} finally { await browser.close(); }
