#lang racket/base
;; SPDX-License-Identifier: MIT
(require racket/match "core.rkt" "store.rkt")
(provide (struct-out view) empty-view select-task selected-task desktop-step)

;; This module does not import racket/gui and can be tested without a display.
(struct view (tasks selected status ok?) #:transparent)
(define empty-view (view '() #f "Refresh to load tasks." #t))

(define (find-task tasks id)
  (and id (for/first ([t (in-list tasks)] #:when (= (task-id t) id)) t)))

(define (selected-task state)
  (find-task (view-tasks state) (view-selected state)))

(define (select-task state id)
  (struct-copy view state
    [selected (and (find-task (view-tasks state) id) id)]))

(define (desktop-step path state action)
  (with-handlers ([exn:fail?
                   (lambda (e)
                     ;; Keep the previous snapshot and selection on failure.
                     (struct-copy view state
                       [status (exn-message e)] [ok? #f]))])
    (define (change f)
      (call-with-store path (lambda (conn) (store-change! conn f))))
    (define tasks
      (match action
        ['refresh (call-with-store path load-tasks)]
        [(list 'add title) (change (lambda (ts) (add-task ts title)))]
        [(list 'completion done?)
         (define t (selected-task state))
         (unless t (raise-user-error 'taskbook "Select a task first"))
         (change (lambda (ts) (set-task-done ts (task-id t) done?)))]
        [_ (raise-argument-error 'desktop-step "desktop action" action)]))
    (define chosen (view-selected state))
    (view tasks (and (find-task tasks chosen) chosen)
          (format "~a task(s) · ~a"
                  (length tasks)
                  (if (eq? action 'refresh) "Refreshed" "Saved"))
          #t)))
