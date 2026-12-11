#!/usr/bin/env bats

SCRIPT="$BATS_TEST_DIRNAME/../pdfsecret"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

make_pdf() {
    local name="${1:-test.pdf}"
    mkdir -p -- "$(dirname -- "$name")"
    printf '%%PDF-1.4\n1 0 obj\n<</Type /Catalog>>\nendobj\ntrailer\n<</Root 1 0 R>>\n%%%%EOF\n' > "$name"
}

setup_mock_cpdf_ok() {
    cat > "$BATS_TEST_TMPDIR/cpdf" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = "-version" ]; then
    echo "cpdf AGPL Version 2.9.1 (mock)"
    exit 0
fi
[ -n "${MOCK_CPDF_LOG:-}" ] && echo "$*" >> "$MOCK_CPDF_LOG"
input="$1"; output=""
while [ $# -gt 0 ]; do
    if [ "$1" = "-o" ]; then output="$2"; break; fi
    shift
done
cp -- "$input" "$output"
EOF
    chmod +x "$BATS_TEST_TMPDIR/cpdf"
    export PATH="$BATS_TEST_TMPDIR:$PATH"
    export MOCK_CPDF_LOG="$BATS_TEST_TMPDIR/cpdf.log"
    : > "$MOCK_CPDF_LOG"
}

setup_mock_cpdf_empty() {
    cat > "$BATS_TEST_TMPDIR/cpdf" <<'EOF'
#!/usr/bin/env bash
while [ $# -gt 0 ]; do
    if [ "$1" = "-o" ]; then : > "$2"; break; fi
    shift
done
exit 0
EOF
    chmod +x "$BATS_TEST_TMPDIR/cpdf"
    export PATH="$BATS_TEST_TMPDIR:$PATH"
}

setup_mock_cpdf_fail() {
    cat > "$BATS_TEST_TMPDIR/cpdf" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
    chmod +x "$BATS_TEST_TMPDIR/cpdf"
    export PATH="$BATS_TEST_TMPDIR:$PATH"
}

setup() {
    WORK="$BATS_TEST_TMPDIR/work"
    mkdir -p "$WORK"
    cd "$WORK"
}

# ---------------------------------------------------------------------------
# --help / --version / -V
# ---------------------------------------------------------------------------

@test "--help exits 0 and prints usage" {
    run "$SCRIPT" --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage:"* ]]
}

@test "-h is alias for --help" {
    run "$SCRIPT" -h
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage:"* ]]
}

@test "--version prints pdfsecret and cpdf version" {
    setup_mock_cpdf_ok
    run "$SCRIPT" --version
    [ "$status" -eq 0 ]
    [[ "$output" == *"pdfsecret "* ]]
    [[ "$output" == *"cpdf"* ]]
}

@test "-V is alias for --version" {
    setup_mock_cpdf_ok
    run "$SCRIPT" -V
    [ "$status" -eq 0 ]
    [[ "$output" == *"pdfsecret "* ]]
    [[ "$output" == *"cpdf"* ]]
}

# ---------------------------------------------------------------------------
# Argument validation
# ---------------------------------------------------------------------------

@test "no args exits 1 with prefixed error" {
    run "$SCRIPT"
    [ "$status" -eq 1 ]
    [[ "$output" == *"pdfsecret:"* ]]
}

@test "unknown option exits 1 with prefixed error" {
    run "$SCRIPT" --notaflag a.pdf
    [ "$status" -eq 1 ]
    [[ "$output" == *"pdfsecret:"* ]]
}

# ---------------------------------------------------------------------------
# . / --all / -a
# ---------------------------------------------------------------------------

@test ". processes all *.pdf and *.PDF in cwd" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    make_pdf B.PDF
    run "$SCRIPT" -v .
    [ "$status" -eq 0 ]
    [[ "$output" == *"a.pdf: stamped"* ]]
    [[ "$output" == *"B.PDF: stamped"* ]]
}

@test "--all and -a are equivalent to ." {
    setup_mock_cpdf_ok
    make_pdf one.pdf
    run "$SCRIPT" -v --all
    [ "$status" -eq 0 ]
    [[ "$output" == *"one.pdf: stamped"* ]]
    run "$SCRIPT" -v -a
    [ "$status" -eq 0 ]
    [[ "$output" == *"one.pdf: stamped"* ]]
}

@test "combining --all with explicit files exits 1" {
    make_pdf a.pdf
    run "$SCRIPT" --all a.pdf
    [ "$status" -eq 1 ]
    [[ "$output" == *"cannot combine"* ]]
}

@test ". with no PDFs exits 1" {
    run "$SCRIPT" .
    [ "$status" -eq 1 ]
    [[ "$output" == *"no PDF files found"* ]]
}

# ---------------------------------------------------------------------------
# Rule of Silence, --verbose, --quiet, --dry-run
# ---------------------------------------------------------------------------

@test "silent on success by default (Rule of Silence)" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" a.pdf
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "--verbose reports stamped file" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" -v a.pdf
    [ "$status" -eq 0 ]
    [[ "$output" == *"a.pdf: stamped"* ]]
}

@test "--quiet overrides --verbose" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" -v -q a.pdf
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "--dry-run prints preview without calling cpdf" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" -n a.pdf
    [ "$status" -eq 0 ]
    [[ "$output" == *"[dry-run]"* ]]
    [ ! -s "$MOCK_CPDF_LOG" ]
}

@test "--quiet suppresses --dry-run output" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" -n -q a.pdf
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

# ---------------------------------------------------------------------------
# Overlay invocation and -- handling
# ---------------------------------------------------------------------------

@test "invokes cpdf with Tajemnica przedsiebiorstwa overlay" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" a.pdf
    [ "$status" -eq 0 ]
    [[ "$(cat "$MOCK_CPDF_LOG")" == *"-add-text Tajemnica przedsiebiorstwa -top 16"* ]]
}

@test "-- allows filenames starting with -" {
    setup_mock_cpdf_ok
    make_pdf "-weird.pdf"
    run "$SCRIPT" -v -- -weird.pdf
    [ "$status" -eq 0 ]
    [[ "$output" == *"stamped"* ]]
}

# ---------------------------------------------------------------------------
# Globs, non-PDF rejection, duplicates, error handling
# ---------------------------------------------------------------------------

@test "expands quoted *.pdf and ** patterns" {
    setup_mock_cpdf_ok
    make_pdf top.pdf
    make_pdf sub/nested.pdf
    run "$SCRIPT" -v '**/*.pdf'
    [ "$status" -eq 0 ]
    [[ "$output" == *"top.pdf"* ]]
    [[ "$output" == *"sub/nested.pdf"* ]]
}

@test "rejects non-PDF files" {
    setup_mock_cpdf_ok
    echo x > note.txt
    run "$SCRIPT" note.txt
    [ "$status" -eq 1 ]
    [[ "$output" == *"not a PDF"* ]]
}

@test "warns and skips duplicate filenames" {
    setup_mock_cpdf_ok
    make_pdf a.pdf
    run "$SCRIPT" -v a.pdf a.pdf
    [ "$status" -eq 1 ]
    [[ "$output" == *"more than once"* ]]
    count=$(echo "$output" | grep -c "stamped")
    [ "$count" -eq 1 ]
}

@test "missing file warns and exits 1" {
    setup_mock_cpdf_ok
    run "$SCRIPT" ghost.pdf
    [ "$status" -eq 1 ]
    [[ "$output" == *"not found"* ]]
}

@test "cpdf failure leaves original intact and no orphan temp files" {
    setup_mock_cpdf_fail
    make_pdf a.pdf
    original=$(cat a.pdf)
    run "$SCRIPT" a.pdf
    [ "$status" -eq 1 ]
    [[ "$output" == *"failed to process"* ]]
    [ "$(cat a.pdf)" = "$original" ]
    leftover=$(ls .pdfsecret.* 2>/dev/null | wc -l | tr -d ' ')
    [ "$leftover" -eq 0 ]
}

@test "empty cpdf output is rejected and original preserved" {
    setup_mock_cpdf_empty
    make_pdf a.pdf
    original=$(cat a.pdf)
    run "$SCRIPT" a.pdf
    [ "$status" -eq 1 ]
    [ "$(cat a.pdf)" = "$original" ]
}
