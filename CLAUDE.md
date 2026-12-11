# pdfsecret

PDF confidentiality overlay tool. Adds `"Tajemnica przedsiebiorstwa"` at the top of each page using `cpdf` as its backend.

## What it does

- Accepts one or more PDF files or quoted glob patterns (`*`, `?`, `[…]`, `**`); `.` / `--all` / `-a` processes all `*.pdf` / `*.PDF` in the current directory
- Errors if called with no arguments
- Adds the `"Tajemnica przedsiebiorstwa"` overlay at the top of each page in-place
- Warns and skips duplicate or non-PDF filenames

## Structure

Single bash script: `pdfsecret`. Symlinked from `/usr/local/bin/pdfsecret` (`make install`; `PREFIX` overridable, default `/usr/local`).

Tests: `tests/pdfsecret.bats` (mock `cpdf` backend — no real PDFs required). Run with `make test`.

Pre-commit hook: `hooks/pre-commit`. Install with `make hooks` (or `bash hooks/install.sh`).

## Dependencies

- `cpdf` (Coherent PDF command-line tools)
- `stat` (macOS `stat -f%Mp%Lp` with Linux `stat --format="%a"` fallback)
- `xattr` (macOS extended attributes preservation)

## Design decisions

- Output is written to a `mktemp` file in the same directory as the source (same filesystem → atomic `mv`) and cleaned up via `trap` on exit/interrupt.
- File permissions and extended attributes are copied before the swap; empty `cpdf` output is rejected.
- Follows the Rule of Silence: silent on success by default; `-v`/`--verbose` reports each stamped file; `-q`/`--quiet` overrides `-v` and `-n`. Errors go to stderr prefixed with `pdfsecret:`.

## Suite

`pdfsecret` is part of the [pdftools](https://github.com/marekkowalczyk/pdftools) suite. Cross-tool CLI and Unix citizenship conventions are documented in [pdftools/CONVENTIONS.md](https://github.com/marekkowalczyk/pdftools/blob/master/CONVENTIONS.md).
