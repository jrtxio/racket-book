#lang racket/base
;; SPDX-License-Identifier: MIT
(require racket/class racket/gui/base racket/list
         "core.rkt" "desktop-controller.rkt")
(provide open-taskbook)

(define (open-taskbook path)
  (define state empty-view)
  (define frame (new frame% [label "Taskbook"] [width 560] [height 420]))
  (define panel (new vertical-panel% [parent frame] [border 16] [spacing 8]))
  (new message% [parent panel] [label "Taskbook · Local teaching database"])
  (define input-row
    (new horizontal-panel% [parent panel] [stretchable-height #f] [spacing 8]))
  (define title
    (new text-field% [parent input-row] [label "Task title"]
         [callback (lambda (_ event)
                     (when (eq? (send event get-event-type) 'text-field-enter)
                       (add!)))]))
  (new button% [parent input-row] [label "Add"]
       [callback (lambda (_ event) (add!))])
  (define tasks-list
    (new list-box% [parent panel] [label "Tasks"] [choices '()]
         [style '(single)] [min-height 150]
         [callback
          (lambda (box event)
            (define index (send box get-selection))
            (set! state
              (select-task state
                (and index (< index (length (view-tasks state)))
                     (task-id (list-ref (view-tasks state) index)))))
            (update-actions!))]))
  (define action-row
    (new horizontal-panel% [parent panel] [stretchable-height #f] [spacing 8]))
  (define complete
    (new button% [parent action-row] [label "Complete"]
         [callback (lambda (_ event) (apply-action! '(completion #t)))]))
  (define reopen
    (new button% [parent action-row] [label "Reopen"]
         [callback (lambda (_ event) (apply-action! '(completion #f)))]))
  (new button% [parent action-row] [label "Refresh"]
       [callback (lambda (_ event) (apply-action! 'refresh))])
  (define status
    (new message% [parent panel] [label "Select a task to change its state."]
         [stretchable-width #t]))

  (define (update-actions!)
    (define t (selected-task state))
    (send complete enable (and t (not (task-done? t)) #t))
    (send reopen enable (and t (task-done? t) #t)))

  (define (render!)
    (send tasks-list set
          (for/list ([t (in-list (view-tasks state))])
            (format "~a [~a] ~a" (task-id t)
                    (if (task-done? t) "x" " ") (task-title t))))
    (define idx
      (for/first ([t (in-list (view-tasks state))] [i (in-naturals)]
                  #:when (equal? (task-id t) (view-selected state))) i))
    (when idx (send tasks-list set-selection idx))
    (update-actions!)
    (send status set-label
          (if (view-ok? state) (view-status state)
              "Not saved or loaded. See the error dialog.")))

  (define (apply-action! action)
    (set! state (desktop-step path state action))
    (render!)
    (unless (view-ok? state)
      (message-box "Taskbook" (view-status state) frame '(ok stop)))
    (view-ok? state))

  (define (add!)
    (when (apply-action! (list 'add (send title get-value)))
      (send title set-value ""))
    (send title focus))

  (render!)
  (send frame show #t)
  (apply-action! 'refresh)
  (send title focus)
  frame)

(module+ main
  (define args (current-command-line-arguments))
  (unless (= (vector-length args) 1)
    (raise-user-error 'taskbook "Usage: racket desktop.rkt DATABASE"))
  (void (open-taskbook (vector-ref args 0))))
