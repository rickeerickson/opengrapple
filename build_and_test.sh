#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Log helpers
log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1"; }

separator() { printf '=%.0s' {1..70}; echo; }

# Error collection for end-of-run summary
FAILED_CHECKS=()
FAILED_OUTPUTS=()

AUTO_FIX=1

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

Runs gofmt, go vet, golangci-lint, go test -race, the gate's own tests,
shellcheck, and markdownlint.

Options:
  --no-auto-fix   Skip the markdownlint --fix pass
  -l, --list      List files that would be checked, then exit
  -h, --help      Show usage
EOF
}

# The gate finds files with git, so outside a work tree it would find none
# and pass every check. Refuse to run instead. In a bare repo or a .git
# directory, rev-parse prints "false" and still exits 0, so check the output.
require_work_tree() {
    if [ "$(git -C "${SCRIPT_DIR}" rev-parse --is-inside-work-tree 2>/dev/null)" != "true" ]; then
        log_error "not a git work tree: ${SCRIPT_DIR}"
        log_error "the gate finds files with git ls-files; run it from a clone"
        exit 2
    fi
}

# Sets FILES to the tracked files, plus untracked files that .gitignore does
# not exclude, that match the pathspecs and exist in the work tree. Paths are
# NUL-delimited so git never quotes them, and each one starts with ./ so a
# name that begins with - can't be read as an option.
FILES=()
collect_files() {
    FILES=()
    local f
    while IFS= read -r -d '' f; do
        if [ -e "${SCRIPT_DIR}/${f}" ]; then
            FILES+=("./${f}")
        fi
    done < <(git -C "${SCRIPT_DIR}" ls-files -z --cached --others --exclude-standard -- "$@" | sort -zu)
}

record_failure() {
    FAILED_CHECKS+=("$1")
    FAILED_OUTPUTS+=("$2")
}

check_gofmt() {
    separator
    log_info "gofmt"
    if ! command -v gofmt >/dev/null 2>&1; then
        log_error "gofmt not found. Install Go: brew install go"
        record_failure "gofmt" "gofmt not installed"
        return 1
    fi
    local output
    collect_files '*.go'
    if [ "${#FILES[@]}" -eq 0 ]; then
        log_warning "no Go files"
        return 0
    fi
    output=$(cd "${SCRIPT_DIR}" && gofmt -l "${FILES[@]}" 2>&1)
    if [ -n "${output}" ]; then
        log_error "gofmt: files need formatting"
        echo "${output}"
        record_failure "gofmt" "${output}"
        return 1
    fi
    log_success "gofmt"
}

check_go_vet() {
    separator
    log_info "go vet"
    local output exit_code=0
    output=$(cd "${SCRIPT_DIR}" && go vet ./... 2>&1) || exit_code=$?
    if [ "${exit_code}" -ne 0 ]; then
        log_error "go vet failed"
        echo "${output}"
        record_failure "go-vet" "${output}"
        return "${exit_code}"
    fi
    log_success "go vet"
}

check_golangci_lint() {
    separator
    log_info "golangci-lint (includes staticcheck)"
    if ! command -v golangci-lint >/dev/null 2>&1; then
        log_error "golangci-lint not found. Install: brew install golangci-lint"
        record_failure "golangci-lint" "golangci-lint not installed"
        return 1
    fi
    local output exit_code=0
    output=$(cd "${SCRIPT_DIR}" && golangci-lint run ./... 2>&1) || exit_code=$?
    if [ "${exit_code}" -ne 0 ]; then
        log_error "golangci-lint failed"
        echo "${output}"
        record_failure "golangci-lint" "${output}"
        return "${exit_code}"
    fi
    log_success "golangci-lint"
}

check_go_test() {
    separator
    log_info "go test -race"
    local output exit_code=0
    output=$(cd "${SCRIPT_DIR}" && go test -race ./... 2>&1) || exit_code=$?
    echo "${output}"
    if [ "${exit_code}" -ne 0 ]; then
        log_error "go test failed"
        record_failure "go-test" "${output}"
        return "${exit_code}"
    fi
    log_success "go test"
}

check_gate_tests() {
    separator
    log_info "gate tests"
    local output exit_code=0
    output=$(bash "${SCRIPT_DIR}/tests/gate_test.sh" 2>&1) || exit_code=$?
    echo "${output}"
    if [ "${exit_code}" -ne 0 ]; then
        log_error "gate tests failed"
        record_failure "gate-tests" "${output}"
        return "${exit_code}"
    fi
    log_success "gate tests"
}

check_shellcheck() {
    separator
    log_info "shellcheck"
    if ! command -v shellcheck >/dev/null 2>&1; then
        log_error "shellcheck not found. Install: brew install shellcheck"
        record_failure "shellcheck" "shellcheck not installed"
        return 1
    fi
    local output exit_code=0
    collect_files '*.sh'
    if [ "${#FILES[@]}" -eq 0 ]; then
        log_warning "no shell files"
        return 0
    fi
    output=$(cd "${SCRIPT_DIR}" && shellcheck --severity=warning "${FILES[@]}" 2>&1) || exit_code=$?
    if [ "${exit_code}" -ne 0 ]; then
        log_error "shellcheck failed"
        echo "${output}"
        record_failure "shellcheck" "${output}"
        return "${exit_code}"
    fi
    log_success "shellcheck"
}

check_markdownlint() {
    separator
    log_info "markdownlint"
    if ! command -v markdownlint-cli2 >/dev/null 2>&1; then
        log_error "markdownlint-cli2 not found. Install: npm install -g markdownlint-cli2"
        record_failure "markdownlint" "markdownlint-cli2 not installed"
        return 1
    fi
    local output exit_code=0
    collect_files '*.md'
    if [ "${#FILES[@]}" -eq 0 ]; then
        log_warning "no markdown files"
        return 0
    fi
    # markdownlint-cli2 reads arguments as globs, where a leading # or ! negates
    # and [ ] { } match patterns. A leading : marks a literal path.
    local literal=("${FILES[@]/#/:}")
    if [ "${AUTO_FIX}" -eq 1 ]; then
        (cd "${SCRIPT_DIR}" && markdownlint-cli2 --fix "${literal[@]}" >/dev/null 2>&1) || true
    fi
    output=$(cd "${SCRIPT_DIR}" && markdownlint-cli2 "${literal[@]}" 2>&1) || exit_code=$?
    if [ "${exit_code}" -ne 0 ]; then
        log_error "markdownlint failed"
        echo "${output}"
        record_failure "markdownlint" "${output}"
        return "${exit_code}"
    fi
    log_success "markdownlint"
}

list_files() {
    local label pattern
    for label in 'Go:*.go' 'Shell:*.sh' 'Markdown:*.md'; do
        pattern="${label#*:}"
        echo "${label%%:*}:"
        collect_files "${pattern}"
        if [ "${#FILES[@]}" -gt 0 ]; then
            printf '  %s\n' "${FILES[@]#./}"
        fi
    done
}

main() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --no-auto-fix) AUTO_FIX=0 ;;
            -l|--list) require_work_tree; list_files; exit 0 ;;
            -h|--help) usage; exit 0 ;;
            *) log_error "unknown option: $1"; usage; exit 2 ;;
        esac
        shift
    done
    require_work_tree

    check_gofmt
    check_go_vet
    check_golangci_lint
    check_go_test
    check_gate_tests
    check_shellcheck
    check_markdownlint

    separator
    if [ "${#FAILED_CHECKS[@]}" -eq 0 ]; then
        log_success "All checks passed!"
        exit 0
    fi
    log_error "Failed checks: ${FAILED_CHECKS[*]}"
    local i
    for i in "${!FAILED_CHECKS[@]}"; do
        log_error "--- ${FAILED_CHECKS[$i]} ---"
        echo "${FAILED_OUTPUTS[$i]}"
        echo
    done
    exit 1
}

# Tests source this file to call one check at a time.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    main "$@"
fi
