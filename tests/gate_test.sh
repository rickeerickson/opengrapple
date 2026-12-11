#!/bin/bash
# Tests for build_and_test.sh file discovery. Each case copies the gate into a
# scratch git repo and sources it to run one check, so no case runs the full
# gate. Run from anywhere: bash tests/gate_test.sh
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GATE="${ROOT}/build_and_test.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
FAILS=0

pass() { echo "ok: $1"; }
fail() { echo "FAIL: $1"; FAILS=$((FAILS + 1)); }

# new_repo prints the path of a fresh git work tree that holds a copy of the gate.
# It runs in a command substitution, so it keeps no state between calls.
new_repo() {
    local dir
    dir="$(mktemp -d "${TMP}/repo.XXXXXX")"
    git -C "${dir}" -c init.defaultBranch=main init -q
    cp "${GATE}" "${dir}/build_and_test.sh"
    echo "${dir}"
}

# run_check <dir> <check function> returns the check's exit status.
run_check() {
    (
        cd "$1" || exit 99
        # shellcheck source=/dev/null
        source ./build_and_test.sh
        # shellcheck disable=SC2034 # read by the sourced check_markdownlint
        AUTO_FIX=0
        "$2"
    ) >/dev/null 2>&1
}

# expect_check <description> <want: pass|fail> <dir> <check function>
expect_check() {
    local code=0
    run_check "$3" "$4" || code=$?
    if { [ "$2" = pass ] && [ "${code}" -eq 0 ]; } || { [ "$2" = fail ] && [ "${code}" -ne 0 ] && [ "${code}" -ne 99 ]; }; then
        pass "$1"
    else
        fail "$1 (want $2, exit ${code})"
    fi
}

# Outside a git work tree, git finds no files. The gate must refuse to run
# rather than pass every check.
test_outside_work_tree() {
    local dir="${TMP}/plain" out code=0
    mkdir -p "${dir}"
    cp "${GATE}" "${dir}/build_and_test.sh"
    out=$(GIT_CEILING_DIRECTORIES="${TMP}" bash "${dir}/build_and_test.sh" --list 2>&1) || code=$?
    if [ "${code}" -ne 0 ] && [[ "${out}" == *"not a git work tree"* ]]; then
        pass "--list outside a work tree fails"
    else
        fail "--list outside a work tree exited ${code}: ${out}"
    fi
    code=0
    out=$(GIT_CEILING_DIRECTORIES="${TMP}" bash "${dir}/build_and_test.sh" --no-auto-fix 2>&1) || code=$?
    if [ "${code}" -ne 0 ] && [[ "${out}" == *"not a git work tree"* ]]; then
        pass "the gate outside a work tree fails"
    else
        fail "the gate outside a work tree exited ${code}"
    fi
}

# A bare repo, or a .git directory, has no work tree. rev-parse exits 0 there,
# so the guard has to read its output.
test_no_work_tree_in_git_dir() {
    local dir out code where
    dir="$(mktemp -d "${TMP}/bare.XXXXXX")"
    git -C "${dir}" -c init.defaultBranch=main init -q --bare
    cp "${GATE}" "${dir}/build_and_test.sh"
    code=0
    out=$(bash "${dir}/build_and_test.sh" --list 2>&1) || code=$?
    if [ "${code}" -ne 0 ] && [[ "${out}" == *"not a git work tree"* ]]; then
        pass "--list in a bare repo fails"
    else
        fail "--list in a bare repo exited ${code}: ${out}"
    fi
    where=$(new_repo)
    cp "${GATE}" "${where}/.git/build_and_test.sh"
    code=0
    out=$(bash "${where}/.git/build_and_test.sh" --list 2>&1) || code=$?
    if [ "${code}" -ne 0 ] && [[ "${out}" == *"not a git work tree"* ]]; then
        pass "--list inside .git fails"
    else
        fail "--list inside .git exited ${code}: ${out}"
    fi
}

# --list prints a non-ASCII path as is, not git's quoted octal form.
test_list_non_ascii() {
    local dir out
    dir=$(new_repo)
    printf '# T\n' > "${dir}/é.md"
    out=$(bash "${dir}/build_and_test.sh" --list 2>&1)
    if [[ "${out}" == *"  é.md"* ]]; then
        pass "--list shows é.md"
    else
        fail "--list output lacks é.md: ${out}"
    fi
}

# A tracked file deleted from the work tree is skipped, not passed to linters.
test_deleted_tracked_file() {
    local dir
    dir=$(new_repo)
    printf '# T\n' > "${dir}/gone.md"
    git -C "${dir}" add gone.md
    rm "${dir}/gone.md"
    printf '# T\n' > "${dir}/ok.md"
    expect_check "a deleted tracked file is skipped" pass "${dir}" check_markdownlint
}

# Each name must reach each linter: clean content passes, bad content fails.
# The names cover non-ASCII, glob syntax, markdownlint-cli2 negation, and a
# leading dash.
test_names_reach_linters() {
    local name dir
    for name in 'é' '[draft]' '#notes' '!notes' '{a,b}' '-dash' 'two words'; do
        dir=$(new_repo)
        printf '# Title\n\nText.\n' > "${dir}/${name}.md"
        expect_check "markdownlint passes clean ${name}.md" pass "${dir}" check_markdownlint
        printf '# Title\n\n\n\nText.\n' > "${dir}/${name}.md"
        expect_check "markdownlint fails bad ${name}.md" fail "${dir}" check_markdownlint

        dir=$(new_repo)
        printf '#!/bin/bash\necho "ok"\n' > "${dir}/${name}.sh"
        expect_check "shellcheck passes clean ${name}.sh" pass "${dir}" check_shellcheck
        # shellcheck disable=SC2016
        printf '#!/bin/bash\necho "${unset_var}"\n' > "${dir}/${name}.sh"
        expect_check "shellcheck fails bad ${name}.sh" fail "${dir}" check_shellcheck

        dir=$(new_repo)
        printf 'package x\n\nfunc f() {}\n' > "${dir}/${name}.go"
        expect_check "gofmt passes clean ${name}.go" pass "${dir}" check_gofmt
        printf 'package x\nfunc  f(){}\n' > "${dir}/${name}.go"
        expect_check "gofmt fails bad ${name}.go" fail "${dir}" check_gofmt
    done
}

test_outside_work_tree
test_no_work_tree_in_git_dir
test_list_non_ascii
test_deleted_tracked_file
test_names_reach_linters

if [ "${FAILS}" -ne 0 ]; then
    echo "${FAILS} gate test(s) failed"
    exit 1
fi
echo "all gate tests passed"
