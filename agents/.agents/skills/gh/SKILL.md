---
name: gh
description: Concise agent guide for GitHub CLI (`gh`) non-interactive usage, multi-line bodies, JSON output, and common workflows.
---

# GitHub CLI (`gh`)

## Core Rules

- **Multi-line bodies:** always use `--body-file` (never `--body`) for PR descriptions, issues, and comments so `\n` is not rendered literally and markdown is not mangled by shell escaping. Prefer a single-quoted heredoc to avoid temp files:
  ```sh
  gh pr comment 123 --body-file - <<'EOF'
  ## Summary
  - Line 1
  - Line 2
  EOF
  ```
- **Never trigger interactive prompts:** pass all required flags explicitly (`--title`, `--body-file`, `--base`, `--head`, `--repo owner/repo`).
- **Avoid pagers:** use `--json` or set `GH_PAGER=cat` when reading output.
- **Structured parsing:** prefer `--json <fields> --jq '<expr>'` over scraping text output.

## Common Workflows

### Pull Requests
```sh
gh pr list --json number,title,headRefName,state
gh pr view 123 --json title,body,state,reviews,comments
gh pr diff 123
gh pr checks 123
gh pr create --title "feat: ..." --base main --body-file - <<'EOF'
...
EOF
gh pr comment 123 --body-file - <<'EOF'
...
EOF
```

### Issues
```sh
gh issue list --json number,title,labels,state
gh issue view 123 --comments
gh issue create --title "bug: ..." --body-file - <<'EOF'
...
EOF
gh issue comment 123 --body-file - <<'EOF'
...
EOF
```

### CI / Workflow Runs
```sh
gh run list --limit 10 --json databaseId,displayTitle,status,conclusion
gh run view <run-id> --log-failed
gh run watch <run-id>
```

### REST / GraphQL Fallback
`gh api` auto-fills `{owner}` and `{repo}` inside a git repo:
```sh
gh api repos/{owner}/{repo}/pulls/123/comments --jq '.[].body'
```
