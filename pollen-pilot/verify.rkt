#lang racket/base
(require racket/file racket/list racket/path racket/string folio/publication)
(provide verify-book)

;; Chapter numbers are public URL components and must stay in their original volumes.
(define volumes
  '(("part-1" 1 5)
    ("part-2" 6 13)
    ("part-3" 14 22)
    ("part-4" 23 26)
    ("part-5" 27 34)
    ("part-6" 35 42)
    ("part-7" 43 60)
    ("appendix" 1 6)))
(define chapter-routes
  (cons "book/preface/"
        (append-map
         (lambda (volume)
           (for/list ([chapter (in-inclusive-range (cadr volume) (caddr volume))])
             (format "book/~a/chapter/~a/" (car volume) chapter)))
         volumes)))
(define sitemap-routes
  (append (list "") (map (lambda (volume) (format "book/~a/" (car volume))) volumes)
          chapter-routes))

(define (verify-book root entries)
  (check (equal? chapter-routes (map (lambda (entry) (hash-ref entry 'url)) entries))
         "Chapter order or public routes changed")
  (for ([route (in-list sitemap-routes)])
    (check (file-exists? (build-path root (string-append route "index.html")))
           "Missing published route /~a" route))
  (define urls (regexp-match* #px"<loc>([^<]+)</loc>"
                              (file->string (build-path root "sitemap.xml"))
                              #:match-select cadr))
  (check (equal? urls (map (lambda (route) (string-append "https://racket.jrtx.site/" route))
                           sitemap-routes))
         "Sitemap differs from the published routes")
  (define legacy-headings (call-with-input-file "pollen-pilot/legacy-headings.rktd" read))
  (for ([entry (in-list entries)])
    (define slug (hash-ref entry 'slug))
    (define html (file->string (build-path root slug "index.html")))
    (check (string-contains? html (string-append "data-slug=\"" slug "\""))
           "Missing explicit route identity for ~a" slug)
    (for ([fragment (in-list (hash-ref legacy-headings slug '()))])
      (define marker (format "id=\"~a\"" (html-escape fragment)))
      (check (= 1 (length (regexp-match* (regexp (regexp-quote marker)) html)))
             "Missing or duplicate legacy heading: ~a#~a" slug fragment)))
  (check (file-exists? (build-path root "404.html")) "Missing recovery page"))
