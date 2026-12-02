#lang racket/base
(require racket/file racket/path racket/list racket/string racket/runtime-path json "tables.rkt")
(define-runtime-path pilot ".")
(define root (build-path pilot 'up "content"))
(define parts '("part-1" "part-2" "part-3" "part-4" "part-5" "part-6" "part-7" "appendix"))
;; Adapt known MDX constructs that the Pollen Markdown parser handles differently.
;; The original source and search index remain untouched.
(define (publication-text text relative)
  (cond
    [(string=? relative "book/part-7/chapter/50")
     ;; List-continuation fences with one leading space are not recognized
     ;; by the current Markdown reader. Publish them as standalone blocks,
     ;; retaining every character of the original example lines.
     (regexp-replace* #px"(?m:^ ([\x60]{3,}[^\r\n]*)$)" text "\\1")]
    [(string=? relative "book/part-7/chapter/58")
     ;; The nested single backtick terminates the inline span prematurely,
     ;; exposing a literal angle bracket to the HTML parser.
     (string-replace text
                     "\x60(ffi-lib <path-or-\x60#f-or-name>)\x60"
                     "``(ffi-lib <path-or-`#f-or-name>)``")]
    [else text]))
(define (stage source relative)
  (define text (file->string source))
  (define heading (regexp-match #px"(?m:^# +([^\r\n]+))" text))
  (unless heading (error 'stage "Missing title: ~a" source))
  (define target (build-path pilot relative "index.html.pmd"))
  (make-parent-directory* target)
  (display-to-file (string-append "#lang pollen\n" (string-replace (publication-tables (publication-text text relative)) "◊" "◊|\"◊\"|"))
                   target #:exists 'truncate/replace)
  (hasheq 'slug relative 'title (string-trim (cadr heading))
          'url (string-append relative "/") 'source (string-append "content/" (path->string (find-relative-path (simplify-path root) (simplify-path source)))) 'text text))
(define entries
  (cons (stage (build-path root "preface.mdx") "book/preface")
        (for*/list ([part (in-list parts)]
                    [file (in-list (sort (filter (lambda (p) (regexp-match? #px"^[0-9]+[.]mdx?$" (path->string p)))
                                                 (directory-list (build-path root part)))
                                         < #:key (lambda (p) (string->number (path->string (path-replace-extension p #""))))))])
          (define slug (path->string (path-replace-extension file #"")))
          (stage (build-path root part file) (string-append "book/" part "/chapter/" slug)))))
(unless (= 64 (length entries)) (error 'stage "Expected 64 source pages; got ~a" (length entries)))
(call-with-output-file (build-path pilot "chapters.js")
  (lambda (out) (display "window.BOOK_CONFIG = {\"title\":\"Racket 编程入门\",\"id\":\"racket-programming\",\"repository\":\"turlamai/racket-programming\",\"branch\":\"master\"};\nwindow.BOOK_CHAPTERS = " out) (write-json entries out) (display ";\n" out))
  #:exists 'truncate/replace)
(printf "Staged ~a pages; MDX semantics still require audit.\n" (length entries))

;; Every staged page uses an explicit relative asset root, independent of hosting prefix.
(define (write-template relative)
  (define prefix (apply string-append (make-list (length (string-split relative "/")) "../")))
  (define target (build-path pilot relative "template.html"))
  (display-to-file
   (string-append "<!doctype html>\n<html lang=\"zh-CN\"><head><meta charset=\"utf-8\"><link rel=\"icon\" href=\"/icon.svg\" type=\"image/svg+xml\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>Racket 编程入门 · 吉人</title><link rel=\"stylesheet\" href=\"" prefix "style.css\"></head><body data-chapter=\"true\" data-root=\"" prefix "\" data-slug=\"" relative "\"><main><nav><a href=\"" prefix "index.html\">返回目录</a></nav>◊(->html doc)<nav id=\"chapter-nav\" aria-label=\"章节翻页\"></nav><details><summary>全书目录与搜索</summary><label for=\"book-search\">搜索全书</label><input id=\"book-search\" type=\"search\"><p id=\"book-count\" role=\"status\"></p><nav id=\"book-toc\" aria-label=\"章节目录\"></nav></details></main><script src=\"" prefix "chapters.js\" charset=\"utf-8\" defer></script><script src=\"" prefix "reader.js\" charset=\"utf-8\" defer></script></body></html>\n")
   target #:exists 'truncate/replace))
(for ([entry (in-list entries)]) (write-template (hash-ref entry 'slug)))
(define (escape-html s)
  (string-replace (string-replace (string-replace s "&" "&amp;") "<" "&lt;") ">" "&gt;"))
(define part-titles
  '("起点：编程与计算的本质" "基础：用 Racket 写点什么"
    "函数式：不动状态的计算" "命令式与状态" "对象与界面"
    "语言设计与计算模型" "走向生产：工程化与实战" "附录"))
(define (count-part part)
  (length (filter (lambda (entry)
                    (string-prefix? (hash-ref entry 'slug) (string-append "book/" part "/chapter/")))
                  entries)))
(call-with-output-file (build-path pilot "index.html")
  (lambda (out)
    (display "<!doctype html><html lang=\"zh-CN\"><head><meta charset=\"utf-8\"><link rel=\"icon\" href=\"/icon.svg\" type=\"image/svg+xml\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>Racket 编程入门 · 吉人</title><link rel=\"stylesheet\" href=\"style.css\"></head><body><main><h1>Racket 编程入门</h1><p>作者：吉人</p><h2>全书目录</h2><nav aria-label=\"分卷目录\"><ul><li><a href=\"book/preface/\">写在前面</a></li>" out)
    (for ([part (in-list parts)] [title (in-list part-titles)] [number (in-naturals 1)])
      (define count (count-part part))
      (fprintf out "<li><a href=\"book/~a/\">~a</a><span class=\"volume-count\">~a 篇</span></li>" part
               (escape-html (if (string=? part "appendix") title (format "第 ~a 部 · ~a" number title))) count))
    (display "</ul></nav><label for=\"book-search\">搜索全书</label><input id=\"book-search\" type=\"search\"><p id=\"book-count\" role=\"status\"></p><nav id=\"book-toc\" aria-label=\"章节目录\"><ol>" out)
    (for ([entry (in-list entries)])
      (fprintf out "<li><a href=\"~a\">~a</a></li>" (hash-ref entry 'url) (escape-html (hash-ref entry 'title))))
    (display "</ol></nav></main><script src=\"chapters.js\" charset=\"utf-8\" defer></script><script src=\"reader.js\" charset=\"utf-8\" defer></script></body></html>" out))
  #:exists 'truncate/replace)

;; Keep original volume landing routes alongside chapter routes.
(for ([part (in-list parts)] [title (in-list part-titles)])
  (define dir (build-path pilot "book" part))
  (make-directory* dir)
  (call-with-output-file (build-path dir "index.html")
    (lambda (out)
      (fprintf out "<!doctype html><html lang=\"zh-CN\"><head><meta charset=\"utf-8\"><link rel=\"icon\" href=\"/icon.svg\" type=\"image/svg+xml\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>~a · Racket 编程入门</title><link rel=\"stylesheet\" href=\"../../style.css\"></head><body data-root=\"../../\"><main><nav><a href=\"../../index.html\">返回全书目录</a></nav><h1>~a</h1><ol>" (escape-html title) (escape-html title))
      (for ([entry (in-list entries)]
            #:when (string-prefix? (hash-ref entry 'slug) (string-append "book/" part "/chapter/")))
        (fprintf out "<li><a href=\"../../~a\">~a</a></li>" (hash-ref entry 'url) (escape-html (hash-ref entry 'title))))
      (display "</ol></main><script src=\"../../chapters.js\" charset=\"utf-8\" defer></script><script src=\"../../reader.js\" charset=\"utf-8\" defer></script></body></html>" out))
    #:exists 'truncate/replace))

;; Preserve the legacy site's discoverability and missing-page recovery.
(call-with-output-file (build-path pilot "sitemap.xml")
  (lambda (out)
    (display "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n" out)
    (for ([route (in-list (append (list "") (map (lambda (part) (string-append "book/" part "/")) parts)
                                 (map (lambda (entry) (hash-ref entry 'url)) entries)))])
      (fprintf out "<url><loc>https://racket.jrtx.site/~a</loc></url>\n" route))
    (display "</urlset>\n" out))
  #:exists 'truncate/replace)
(display-to-file
 "<!doctype html><html lang=\"zh-CN\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>页面不存在 | Racket 编程入门</title><link rel=\"stylesheet\" href=\"/style.css\"><link rel=\"icon\" href=\"/icon.svg\"></head><body><main><p>404</p><h1>这一页不存在</h1><p>你找的章节可能换了地址，也可能还没写出来。</p><nav><a href=\"/\">回到首页</a> · <a href=\"/book/part-1/chapter/1/\">从第 1 章开始</a></nav></main></body></html>"
 (build-path pilot "404.html") #:exists 'truncate/replace)
