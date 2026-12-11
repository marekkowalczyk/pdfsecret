# pdfsecret

Adds a `"Tajemnica przedsiebiorstwa"` overlay at the top of each page in PDF files, in-place.

## Usage

```bash
pdfsecret .                        # stamp all *.pdf / *.PDF in current directory
pdfsecret -a                       # same
pdfsecret report.pdf notes.pdf     # stamp specific files
pdfsecret -n .                     # dry-run: show what would happen, modify nothing
pdfsecret -v .                     # verbose: report each file as it's stamped
pdfsecret -q .                     # quiet: no output unless there's an error
pdfsecret -- -oddly-named.pdf      # use -- to pass filenames starting with -
```

`pdfsecret` is silent on success by default (the Rule of Silence) — pass `-v` to see which files were stamped.

## Options

| Flag | Long form | Description |
|------|-----------|-------------|
| `.` or `-a` | `--all` | Process all `*.pdf` / `*.PDF` in current directory |
| `-n` | `--dry-run` | Show what would be done without modifying files |
| `-v` | `--verbose` | Report each file as it's stamped (default: silent on success) |
| `-q` | `--quiet` | Suppress all non-error output, overriding `-v` |
| `-V` | `--version` | Print version and backend version, then exit |
| `-h` | `--help` | Print help and exit |
| `--` | | End of options; treat remaining args as filenames |

## Installation

```bash
git clone https://github.com/marekkowalczyk/pdfsecret.git
cd pdfsecret
make install
```

`make install` symlinks `pdfsecret` into `$PREFIX/bin` (default `PREFIX=/usr/local`; override with `make install PREFIX=...`). Run `make uninstall` to remove it.

Or install the full [pdftools](https://github.com/marekkowalczyk/pdftools) suite.

## Requirements

- [cpdf](https://www.coherentpdf.com/) (Coherent PDF command-line tools)
- bash

## How it works

For each PDF file:

1. Runs `cpdf -add-text "Tajemnica przedsiebiorstwa"` at the top of each page
2. Writes output to a temp file (`mktemp`) in the same directory as the source
3. Copies file permissions and extended attributes (Finder tags, Spotlight comments) to the temp file
4. Replaces the original atomically (`mv`) if output is non-empty
5. Cleans up the temp file on exit, even if interrupted

## Development

```bash
make hooks   # install the pre-commit hook (runs the test suite before every commit)
make test    # run the bats suite
```

## License

MIT
