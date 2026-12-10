#lang racket/base
(require racket/list racket/string folio/publication)
(provide parts part-titles book-directory)

(define parts '("part-1" "part-2" "part-3" "part-4" "part-5" "part-6" "part-7" "appendix"))
(define part-titles
  '("起点：编程与计算的本质" "基础：用 Racket 写点什么"
    "函数式：不动状态的计算" "命令式与状态" "对象与界面"
    "语言设计与计算模型" "走向生产：工程化与实战" "附录"))
(define volume-names '("一" "二" "三" "四" "五" "六" "七"))

(define (book-directory entries)
  (grouped-directory
   entries
   (cons "book/preface"
         (for/list ([part (in-list parts)] [title (in-list part-titles)] [i (in-naturals)])
           (list (if (string=? part "appendix") title
                     (format "第~a卷 · ~a" (list-ref volume-names i) title))
                 (for/list ([entry (in-list entries)]
                            #:when (string-prefix? (hash-ref entry 'slug)
                                                   (string-append "book/" part "/chapter/")))
                   (hash-ref entry 'slug)))))))
