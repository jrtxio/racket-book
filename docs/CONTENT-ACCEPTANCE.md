# Content acceptance and publication handoff

The editorial revision covers 60 chapters and six appendices, with the
preface. The foundations revision adds reader routes, collection examples and a small task model. The teaching route uses Glaze, Rivet and Loom, with
Taskly as the integrated case. Folio publishes this material through
Pollen on full Racket 9.3.

## Publication checks

Run these checks from the repository root after installing the pinned Folio
revision from the [build guide](../pollen-pilot/README.md):

```sh
bash scripts/check-book
raco folio build
raco folio check
```

The book checks cover source numbering, README titles, image references and
alternative text, internal links, Racket syntax, 60 selected example groups
extracted directly from the manuscript, the standalone Taskbook project tests (including actual CLI subprocesses, SQLite rollback and local HTTP handler/CLI data interoperability, display-independent desktop controller tests and desktop module compilation), and Web and FFI smoke tests. The
shared CI action builds twice, compares the output trees and runs browser
checks for every chapter, including rendered code fidelity.

The verifier requires the existing chapter and volume paths, including the
preface, home page and sitemap. The new appendices use chapter numbers 4–6
under the existing appendix URL structure. Heading fragments removed by the
editorial revision resolve at the start of the original chapter. Identical
headings retain their existing fragments.

## Optional library experiments

The Validate/CRC lab runs separately via `bash examples/library-labs/check.sh`. The pinned Loom HTTP smoke runs separately via `bash examples/framework-labs/check-loom.sh`, with its own temporary checkout and package environment. The Keel contract lab runs separately via `bash examples/contract-lab/check.sh` using a temporary package environment and a pinned upstream revision. Its workflow is independent of the publication job; a green publication run alone is not evidence of a passing optional lab. Folio examples reuse the publication pin and existing reproducibility checks rather than adding a moving dependency. The descriptor compatibility checks do not verify any real Rivet or Glaze transport.

## Native FFI verification

`bash tests/check-native-ffi.sh` compiles a temporary C shared library with `cc` and invokes it through real FFI bindings, using `raco test` so RackUnit failures fail the command. The independent native FFI workflow runs on Ubuntu and macOS; check both jobs on the relevant commit. It covers fixed-width values, synchronous callbacks, buffer capacity, embedded NUL and the untouched sentinel. It does not cover Windows, asynchronous callbacks, arbitrary C libraries or an embedded Racket host. The ordinary Web and FFI smoke checks also use `raco test` to make assertion failures fail publication.

## Scope of runtime verification

The selected examples do not cover every interactive snippet or platform.
Native-window behavior, full Loom and Taskly integration beyond the selected smoke, and the appearance
of every illustration on physical mobile devices still require separate
verification. Publication checks and runtime verification have separate
evidence.

## Deployment and recovery

Production deploys the verified Folio artifact from `master` to
`racket.jrtx.site`. To recover the previous edition, revert the editorial
merge on `master` and allow the same workflow to verify and deploy the
previous manuscript.
