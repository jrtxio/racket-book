#lang racket/base
;; SPDX-License-Identifier: MIT
(require json racket/match "core.rkt" "store.rkt")
(provide run-cli)

(define usage "Usage: racket cli.rkt DATABASE {init|add TITLE|list|done ID|reopen ID|export}")

(define (parse-id raw)
  (unless (regexp-match? #px"^[1-9][0-9]*$" raw)
    (error 'taskbook "ID must be a positive decimal integer"))
  (string->number raw))

(define (show-tasks tasks out)
  (for ([t (in-list tasks)])
    (fprintf out "~a [~a] ~a\n" (task-id t)
             (if (task-done? t) "x" " ") (task-title t))))

(define (export-tasks tasks out)
  (write-json
   (hasheq 'version 1
           'tasks (for/list ([t (in-list tasks)])
                    (hasheq 'id (task-id t)
                            'title (task-title t)
                            'done (task-done? t))))
   out)
  (newline out))

(define (run-cli args [out (current-output-port)] [err (current-error-port)])
  (with-handlers ([exn:fail?
                   (lambda (e)
                     (fprintf err "taskbook: ~a\n" (exn-message e))
                     1)])
    (match args
      [(list path "init")
       (create-store! path)
       (displayln "initialized" out)
       0]
      [(list path "add" title)
       (call-with-store path
         (lambda (conn)
           (define tasks (store-change! conn (lambda (ts) (add-task ts title))))
           (fprintf out "added ~a\n" (task-id (car (reverse tasks))))))
       0]
      [(list path "list")
       (call-with-store path (lambda (conn) (show-tasks (load-tasks conn) out)))
       0]
      [(list path (and action (or "done" "reopen")) raw-id)
       (define id (parse-id raw-id))
       (call-with-store path
         (lambda (conn)
           (store-change! conn
             (lambda (ts) (set-task-done ts id (string=? action "done"))))))
       (fprintf out "~a ~a\n" action id)
       0]
      [(list path "export")
       (call-with-store path (lambda (conn) (export-tasks (load-tasks conn) out)))
       0]
      [_
       (displayln usage err)
       2])))

(module+ main
  (exit (run-cli (vector->list (current-command-line-arguments)))))
