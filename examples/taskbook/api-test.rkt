#lang racket/base
;; SPDX-License-Identifier: MIT
(require rackunit racket/file racket/port racket/promise json net/url
         web-server/http "api.rkt" "cli.rkt" "store.rkt" "core.rkt")

(define auth (header #"Authorization" #"Bearer book-test"))
(define content (header #"Content-Type" #"application/json"))

(define (req method path [body #f] [headers (list auth content)])
  (request method (string->url (string-append "http://127.0.0.1:8766" path))
           headers (delay '()) body "127.0.0.1" 8766 "127.0.0.1"))

(define (body-of response)
  (bytes->jsexpr
   (call-with-output-bytes (response-output response))))

(define (status handler method path [body #f] [headers (list auth content)])
  (response-code (handler (req method path body headers))))

(define dir (make-temporary-file "taskbook-api-~a" 'directory))
(dynamic-wind
 void
 (lambda ()
   (define path (build-path dir "tasks.sqlite"))
   (create-store! path)
   (define handler (make-task-handler path "book-test"))
   (check-equal? (status handler #"GET" "/tasks" #f '()) 401)
   (check-equal? (status handler #"DELETE" "/tasks") 405)
   (check-equal? (status handler #"GET" "/missing") 404)
   (check-equal? (body-of (handler (req #"GET" "/tasks")))
                 (hasheq 'version 1 'tasks '()))
   (check-equal? (status handler #"POST" "/tasks" #"{" ) 400)
   (check-equal? (status handler #"POST" "/tasks" #"[]" ) 400)
   (check-equal? (status handler #"POST" "/tasks" #"{} {}") 400)
   (check-equal? (status handler #"POST" "/tasks" #"{\"title\":\" \"}") 400)
   (check-equal? (status handler #"POST" "/tasks" #"{\"title\":\"Read\"}"
                         (list auth)) 415)
   (check-equal? (status handler #"POST" "/tasks" (make-bytes 4097 32)) 413)
   (define added (handler (req #"POST" "/tasks" #"{\"title\":\" Read \"}")))
   (check-equal? (response-code added) 201)
   (check-equal? (body-of added)
                 (hasheq 'version 1
                         'tasks (list (hasheq 'id 1 'title "Read" 'done #f))))
   (check-equal? (status handler #"POST" "/tasks/1/completion"
                         #"{\"done\":true}") 200)
   (check-equal? (status handler #"POST" "/tasks/9/completion"
                         #"{\"done\":false}") 404)
   (check-equal? (status handler #"POST" "/tasks/1/completion"
                         #"{\"done\":\"false\"}") 400)
   (check-equal? (status handler #"POST" "/tasks/0/completion"
                         #"{\"done\":false}") 400)
   ;; The CLI observes API writes and the API observes CLI writes.
   (define out (open-output-string))
   (define err (open-output-string))
   (check-equal? (run-cli (list (path->string path) "list") out err) 0)
   (check-equal? (get-output-string out) "1 [x] Read\n")
   (check-equal? (run-cli (list (path->string path) "reopen" "1")
                         (open-output-string) err) 0)
   (check-equal? (body-of (handler (req #"GET" "/tasks")))
                 (hasheq 'version 1
                         'tasks (list (hasheq 'id 1 'title "Read" 'done #f))))
   (check-equal? (get-output-string err) "")
   (define missing (make-task-handler (build-path dir "absent.sqlite") "book-test"))
   (check-equal? (status missing #"GET" "/tasks") 500)
   (check-false (file-exists? (build-path dir "absent.sqlite"))))
 (lambda () (delete-directory/files dir)))
