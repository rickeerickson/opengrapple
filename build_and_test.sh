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

Runs gofmt, go vet, golangci-lint, go test -race, shellcheck, and markdownlint.

Options:
  --no-auto-fix   Skip the markdownlint --fix pass
  -l, --list      List files that would be checked, then exit
  -h, --help      Show usage
EOF
}

# Tracked files plus untracked files that .gitignore does not exclude.
discover() {
    git -C "${SCRIPT_DIR}" ls-files --cached --others --exclude-standard "$@" 2>/dev/null | sort -u
}

discover_go_files() { discover '*.go'; }
discover_sh_files() { discover '*.sh'; }
discover_md_files() { discover '*.md'; }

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
    local files output f
    files=()
    while IFS= read -r f; do files+=("${f}"); done < <(discover_go_files)
    if [ "${#files[@]}" -eq 0 ]; then
        log_warning "no Go files"
        return 0
    fi
    output=$(cd "${SCRIPT_DIR}" && gofmt -l "${files[@]}" 2>&1)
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

check_shellcheck() {
    separator
    log_info "shellcheck"
    if ! command -v shellcheck >/dev/null 2>&1; then
        log_error "shellcheck not found. Install: brew install shellcheck"
        record_failure "shellcheck" "shellcheck not installed"
        return 1
    fi
    local files output f exit_code=0
    files=()
    while IFS= read -r f; do files+=("${f}"); done < <(discover_sh_files)
    if [ "${#files[@]}" -eq 0 ]; then
        log_warning "no shell files"
        return 0
    fi
    output=$(cd "${SCRIPT_DIR}" && shellcheck --severity=warning "${files[@]}" 2>&1) || exit_code=$?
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
    local files output f exit_code=0
    files=()
    while IFS= read -r f; do files+=("${f}"); done < <(discover_md_files)
    if [ "${#files[@]}" -eq 0 ]; then
        log_warning "no markdown files"
        return 0
    fi
    if [ "${AUTO_FIX}" -eq 1 ]; then
        (cd "${SCRIPT_DIR}" && markdownlint-cli2 --fix "${files[@]}" >/dev/null 2>&1) || true
    fi
    output=$(cd "${SCRIPT_DIR}" && markdownlint-cli2 "${files[@]}" 2>&1) || exit_code=$?
    if [ "${exit_code}" -ne 0 ]; then
        log_error "markdownlint failed"
        echo "${output}"
        record_failure "markdownlint" "${output}"
        return "${exit_code}"
    fi
    log_success "markdownlint"
}

list_files() {
    echo "Go:";       discover_go_files | sed 's/^/  /'
    echo "Shell:";    discover_sh_files | sed 's/^/  /'
    echo "Markdown:"; discover_md_files | sed 's/^/  /'
}

main() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --no-auto-fix) AUTO_FIX=0 ;;
            -l|--list) list_files; exit 0 ;;
            -h|--help) usage; exit 0 ;;
            *) log_error "unknown option: $1"; usage; exit 2 ;;
        esac
        shift
    done

    check_gofmt
    check_go_vet
    check_golangci_lint
    check_go_test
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

main "$@"
