# Automated Payment Ledger CI Pipeline

Personal configuration:
- Maintainer ID: `241008879`
- Last Student ID digit: `9`
- High-value threshold: `500 + (9 * 50) = 950`

## Windows setup (Git Bash)

1. Create an empty **Public** GitHub repository named `ledger-ci-241008879`.
2. Open Git Bash in this extracted project directory.
3. Make scripts executable:
   ```bash
   chmod +x scripts/*.sh
   ```
4. Before the first push, install the bootstrap workflow:
   ```bash
   cp bootstrap/ci.yml .github/workflows/ci.yml
   git init -b main
   git add .gitignore .github/workflows/ci.yml bootstrap
   git commit -m "Bootstrap repository and register ledger-ci-gate"
   git remote add origin https://github.com/YOUR_GITHUB_USERNAME/ledger-ci-241008879.git
   git push -u origin main
   ```
5. On GitHub, open Actions and wait for the `ledger-ci-gate` job to pass.
6. Create the `Protect Main` ruleset as described in the assignment:
   - Enforcement: Active
   - Target: Include default branch
   - Require a pull request before merging; approvals: 0
   - Require status checks to pass
   - Require branches to be up to date
   - Required check: `ledger-ci-gate`
7. Create the feature branch:
   ```bash
   git checkout -b feature/build-pipeline
   ```
8. Replace the dummy workflow with the completed workflow:
   ```bash
   cp bootstrap/ci-final.yml .github/workflows/ci.yml
   chmod +x scripts/*.sh
   ./scripts/check_ledger.sh
   diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt
   ```
9. Commit and push the feature branch, then open PR #1 into `main`.
10. After PR #1 is merged, follow the assignment's PR #2 instructions to demonstrate the red failure and green fix.

## Local test commands

```bash
chmod +x scripts/*.sh
./scripts/check_ledger.sh
./scripts/generate_ledger.sh batches
```

Note: Run the commands in Git Bash, not Windows CMD or PowerShell.
