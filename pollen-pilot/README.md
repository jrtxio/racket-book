# Folio publication adapter

Run the following from the book root with full Racket 9.3. The same Folio commit
is pinned in [CI](../.github/workflows/verify.yml).

```sh
git clone https://github.com/turlamai/folio.git /tmp/racket-programming-folio
git -C /tmp/racket-programming-folio checkout --detach bde428868301d92b85bafacdc5801ad6c614b11d
export PLTUSERHOME=$(mktemp -d)
/tmp/racket-programming-folio/scripts/install
raco folio build
raco folio check
python3 -m http.server 8765 --directory dist
```

Use a new target with `raco folio --output <path> build` to rebuild while the
previous output is still present. The manuscript adapter owns the book's URLs
and editorial checks. Folio owns reading, styling, indexing and rendering.
