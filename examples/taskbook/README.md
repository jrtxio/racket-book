# Taskbook — a small teaching application

**English** · [简体中文](README.zh-CN.md)

Companion project to chapter 59. The code is original to this book and licensed under [MIT](../../LICENSE-CODE); it is not copied from Taskly and has a separate data format. Requires full Racket 9.3; no third-party packages.

From this directory, run these commands with a new, unused database path (not a real Taskly database):

```sh
raco test taskbook-test.rkt
racket cli.rkt practice.sqlite init
racket cli.rkt practice.sqlite add "Read a chapter"
racket cli.rkt practice.sqlite add "Write a test"
racket cli.rkt practice.sqlite done 1
racket cli.rkt practice.sqlite list
racket cli.rkt practice.sqlite reopen 1
racket cli.rkt practice.sqlite export
```

After done, list shows:

```text
1 [x] Read a chapter
2 [ ] Write a test
```

- core.rkt: immutable task records, validated fields, pure add/complete/reopen/filter rules. Task IDs are unique, positive SQLite integers. The teaching project has no delete operation.
- store.rkt: explicit SQLite file initialization, version check, parameterized SQL, transactional snapshot update and disconnect.
- cli.rkt: explicit database argument, textual list and versioned JSON export; nonzero exit on errors (1 for operational failure, 2 for usage).
- taskbook-test.rkt: domain tests, real CLI subprocesses, restart persistence, invalid input, and an injected SQL failure after a partial transaction.

The project assumes a small local dataset and one interactive writer at a time. A transaction replaces the entire snapshot for pedagogical clarity, not performance; concurrent writers may encounter database busy errors, and there is no retry policy. The version check is not a full schema/security verifier. Initialization never deliberately truncates an existing file; if it fails after creating a new file, inspect that file before retrying with a new path. Export is a JSON snapshot, not a tested backup/restore workflow. No encryption, production migration, delete, GUI, Web adapter or packaged release is included. To try another UI, reuse core.rkt and store.rkt rather than recreating rules; the book's Glaze, Rivet and Loom examples are independent starting points, not adapters already integrated with Taskbook.

Start with the tests; then implement a pure rename-task rule and its ordinary, missing-ID and empty-title cases, followed by a CLI entry and transaction tests.
