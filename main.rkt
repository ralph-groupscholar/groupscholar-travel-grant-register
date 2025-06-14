#lang racket

(require racket/cmdline
         racket/date
         racket/format
         "lib/db.rkt"
         "lib/config.rkt")

(define (usage)
  (displayln "Group Scholar Travel Grant Register")
  (displayln "Commands: init | seed | add | list | summary | log")
  (displayln "Run: racket main.rkt <command> --help for options")
  (exit 0))

(define (require-field label value)
  (when (or (not value) (string=? value ""))
    (error 'input (format "Missing required field: ~a" label))))

(define (require-status status)
  (unless (member status status-values)
    (error 'input (format "Invalid status. Use one of: ~a" (string-join status-values ", ")))))

(define (run-init _args)
  (with-connection
   (lambda (conn)
     (ensure-schema conn)
     (displayln "Schema ready."))))

(define (run-seed _args)
  (with-connection
   (lambda (conn)
     (ensure-schema conn)
     (seed-data conn)
     (displayln "Seed data inserted."))))

(define (run-add args)
  (define name #f)
  (define program #f)
  (define destination #f)
  (define amount #f)
  (define status "requested")
  (define depart #f)
  (define return #f)
  (define notes #f)
  (command-line
   #:program "travel-grant-register add"
   #:argv args
   ["--name" n "Scholar name" (set! name n)]
   ["--program" p "Program name" (set! program p)]
   ["--destination" d "Destination" (set! destination d)]
   ["--amount" a "Amount" (set! amount (string->number a))]
   ["--status" s "Status" (set! status s)]
   ["--depart" d "Departure date (YYYY-MM-DD)" (set! depart d)]
   ["--return" r "Return date (YYYY-MM-DD)" (set! return r)]
   ["--notes" n "Notes" (set! notes n)])
  (require-field "name" name)
  (require-field "program" program)
  (require-field "destination" destination)
  (require-field "amount" amount)
  (require-status status)
  (with-connection
   (lambda (conn)
     (ensure-schema conn)
     (define id (insert-grant conn name program destination amount status depart return notes))
     (displayln (format "Grant created with id ~a" id)))))

(define (format-row row)
  (define id (vector-ref row 0))
  (define name (vector-ref row 1))
  (define program (vector-ref row 2))
  (define destination (vector-ref row 3))
  (define amount (vector-ref row 4))
  (define status (vector-ref row 5))
  (define depart (vector-ref row 6))
  (define return (vector-ref row 7))
  (define requested (vector-ref row 8))
  (format "~a | ~a | ~a | ~a | $~a | ~a | ~a | ~a | ~a"
          id name program destination amount status depart return requested))

(define (run-list _args)
  (with-connection
   (lambda (conn)
     (ensure-schema conn)
     (define rows (list-grants conn))
     (displayln "id | scholar | program | destination | amount | status | depart | return | requested")
     (for ([row rows])
       (displayln (format-row row))))))

(define (run-summary _args)
  (with-connection
   (lambda (conn)
     (ensure-schema conn)
     (define rows (summarize-grants conn))
     (displayln "status | total | amount")
     (for ([row rows])
       (displayln (format "~a | ~a | $~a"
                          (vector-ref row 0)
                          (vector-ref row 1)
                          (vector-ref row 2)))))))

(define (run-log args)
  (define grant-id #f)
  (define action #f)
  (define notes #f)
  (command-line
   #:program "travel-grant-register log"
   #:argv args
   ["--grant-id" g "Grant id" (set! grant-id (string->number g))]
   ["--action" a "Action" (set! action a)]
   ["--notes" n "Notes" (set! notes n)])
  (require-field "grant-id" grant-id)
  (require-field "action" action)
  (with-connection
   (lambda (conn)
     (ensure-schema conn)
     (insert-log conn grant-id action notes)
     (displayln "Log entry recorded."))))

(define args (vector->list (current-command-line-arguments)))

(when (null? args) (usage))

(define cmd (car args))
(define rest-args (cdr args))

(case cmd
  [("init") (run-init rest-args)]
  [("seed") (run-seed rest-args)]
  [("add") (run-add rest-args)]
  [("list") (run-list rest-args)]
  [("summary") (run-summary rest-args)]
  [("log") (run-log rest-args)]
  [else (usage)])
