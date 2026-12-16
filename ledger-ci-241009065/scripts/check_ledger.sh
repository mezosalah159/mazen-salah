#!/usr/bin/env bash
set -u

failures=0

check_structure() {
    local path
    for path in batches scripts tests/sample_batches; do
        if [[ -d "$path" ]]; then
            echo "[PASS] Directory exists: $path"
        else
            echo "[FAIL] Missing directory: $path"
            ((failures += 1))
        fi
    done

    if [[ -f tests/expected_output.txt ]]; then
        echo "[PASS] Expected output file exists"
    else
        echo "[FAIL] Missing tests/expected_output.txt"
        ((failures += 1))
    fi
}

check_scripts() {
    local script first_line
    shopt -s nullglob
    local script_files=(scripts/*.sh)

    if (( ${#script_files[@]} == 0 )); then
        echo "[FAIL] No shell scripts found in scripts/"
        ((failures += 1))
        return
    fi

    for script in "${script_files[@]}"; do
        IFS= read -r first_line < "$script" || first_line=""
        if [[ "$first_line" == "#!/usr/bin/env bash" || "$first_line" == "#!/bin/bash" ]]; then
            echo "[PASS] Valid shebang: $script"
        else
            echo "[FAIL] Invalid shebang: $script"
            ((failures += 1))
        fi

        if [[ -x "$script" ]]; then
            echo "[PASS] Executable: $script"
        else
            echo "[FAIL] Not executable: $script"
            ((failures += 1))
        fi

        if bash -n "$script"; then
            echo "[PASS] Bash syntax: $script"
        else
            echo "[FAIL] Bash syntax error: $script"
            ((failures += 1))
        fi
    done
}

check_secrets() {
    if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/; then
        echo "[FAIL] Potential secret detected"
        ((failures += 1))
    else
        echo "[PASS] No prohibited secret patterns found"
    fi
}

check_batches() {
    local file line tx_id category status amount extra row_number
    shopt -s nullglob
    local csv_files=(batches/*.csv)

    if (( ${#csv_files[@]} == 0 )); then
        echo "[FAIL] No production CSV files found"
        ((failures += 1))
        return
    fi

    for file in "${csv_files[@]}"; do
        if [[ ! -s "$file" ]]; then
            echo "[FAIL] Empty CSV file: $file"
            ((failures += 1))
            continue
        fi

        row_number=0
        while IFS=, read -r tx_id category status amount extra || [[ -n "${tx_id:-}${category:-}${status:-}${amount:-}${extra:-}" ]]; do
            ((row_number += 1))
            if [[ -z "${tx_id:-}" || -z "${category:-}" || -n "${extra:-}" ]]; then
                echo "[FAIL] $file row $row_number: expected exactly 4 columns and non-empty TX_ID/category"
                ((failures += 1))
                continue
            fi

            if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
                echo "[FAIL] $file row $row_number: invalid status '$status'"
                ((failures += 1))
            fi

            if [[ ! "$amount" =~ ^[0-9]+$ ]] || (( 10#$amount <= 0 )); then
                echo "[FAIL] $file row $row_number: amount must be a positive integer"
                ((failures += 1))
            fi
        done < "$file"
    done
}

check_functional_test() {
    if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
        echo "[PASS] Functional report test"
    else
        echo "[FAIL] Functional report test"
        ((failures += 1))
    fi
}

echo "=== Phase 1: Structure ==="
check_structure
echo
echo "=== Phase 2: Script Hygiene & Syntax ==="
check_scripts
echo
echo "=== Phase 3: Secret Scan ==="
check_secrets
echo
echo "=== Phase 4: CSV Schema Validation ==="
check_batches
echo
echo "=== Phase 5: Automated Functional Test ==="
check_functional_test
echo

if (( failures == 0 )); then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!" >&2
    exit 1
fi
