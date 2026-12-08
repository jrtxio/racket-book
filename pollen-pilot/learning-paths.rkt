#lang racket/base
(require json racket/list racket/string folio/publication)
(provide read-learning-paths learning-directory library-directory)

(define (nonempty-text? v)
  (and (string? v) (not (string=? (string-trim v) ""))))

(define (read-learning-paths)
  (define groups (call-with-input-file "pollen-pilot/learning-paths.json" read-json))
  (check (and (list? groups) (= (length groups) 5)) "Expected five learning areas")
  (define numbers '())
  (for ([group (in-list groups)] [i (in-naturals 1)])
    (check (equal? (hash-ref group 'id) (format "learning-~a" i))
           "Unexpected learning area ID")
    (for ([key '(title title_en description description_en)])
      (check (nonempty-text? (hash-ref group key #f)) "Missing area field ~a" key))
    (define topics (hash-ref group 'topics))
    (check (pair? topics) "Area has no topics: ~a" i)
    (for ([topic (in-list topics)])
      (for ([key '(title title_en)])
        (check (nonempty-text? (hash-ref topic key #f)) "Missing topic field ~a" key))
      (define chapters (hash-ref topic 'chapters))
      (check (and (pair? chapters)
                  (andmap exact-positive-integer? chapters)
                  (equal? chapters (range (car chapters) (add1 (last chapters)))))
             "Invalid topic chapter range")
      (set! numbers (append numbers chapters))))
  (check (equal? (sort numbers <) (range 1 61))
         "Learning directory must assign each of 60 chapters exactly once")
  (define libraries (hash-ref (last groups) 'library_links))
  (check (pair? libraries) "Missing library practice index")
  (for ([library (in-list libraries)])
    (check (and (nonempty-text? (hash-ref library 'title #f))
                (member (hash-ref library 'chapter #f) numbers))
           "Invalid library practice link"))
  (check (not (check-duplicates (map (lambda (lib) (hash-ref lib 'title)) libraries)))
         "Duplicate library name")
  groups)

(define (chapter-entry entries n)
  (define matches
    (filter (lambda (entry)
              (regexp-match? (pregexp (format "^book/part-[1-7]/chapter/~a$" n))
                             (hash-ref entry 'slug)))
            entries))
  (check (= (length matches) 1) "Cannot resolve learning chapter ~a" n)
  (car matches))

(define (entry-link entry [label (hash-ref entry 'title)])
  (format "<a href=\"~a\">~a</a>"
          (html-escape (hash-ref entry 'url)) (html-escape label)))

(define (learning-directory groups entries)
  (define appendices
    (filter (lambda (entry) (string-prefix? (hash-ref entry 'slug) "book/appendix/chapter/"))
            entries))
  (define outline
    (cons "book/preface"
          (append
           (for/list ([group (in-list groups)] [i (in-naturals 1)])
             (list (format "第 ~a 部分 · ~a · ~a" i (hash-ref group 'title)
                           (hash-ref group 'description))
                   (for/list ([topic (in-list (hash-ref group 'topics))])
                     (list (hash-ref topic 'title)
                           (for/list ([n (in-list (hash-ref topic 'chapters))])
                             (hash-ref (chapter-entry entries n) 'slug))))))
           (list (list "附录" (map (lambda (entry) (hash-ref entry 'slug)) appendices))))))
  ;; Previous homepage group fragments still resolve at the directory start.
  ;; The shared renderer owns all group markup and keyboard behavior.
  (string-append
   (apply string-append
          (for/list ([id (in-list (append (map (lambda (g) (hash-ref g 'id)) groups)
                                          (list "learning-appendix")))])
            (format "<span id=\"~a\" aria-hidden=\"true\" style=\"display:block\"></span>"
                    (html-escape id))))
   (grouped-directory entries outline)))

(define (library-directory groups entries)
  (string-append
   "<ul>"
   (apply string-append
          (for/list ([lib (in-list (hash-ref (last groups) 'library_links))])
            (define n (hash-ref lib 'chapter))
            (format "<li>~a</li>"
                    (entry-link (chapter-entry entries n)
                                (format "~a · 第 ~a 章" (hash-ref lib 'title) n)))))
   "</ul>"))
