---
name: rg
description: Concise agent reference for ripgrep (`rg`) flags, filtering, regex modes, and gotchas.
---

# ripgrep (`rg`)

Recursive regex search. Defaults: respects `.gitignore`, skips hidden and binary files, uses Rust regex (linear-time; no look-around or backreferences).

## Syntax

```sh
rg [OPTIONS] PATTERN [PATH...]
rg [OPTIONS] -e PATTERN1 -e PATTERN2 [PATH...]
rg --files [PATH...]          # list searchable files without searching
rg --type-list                # list built-in file types
```

## High-Value Flags

### Matching
- `-F` / `--fixed-strings` — literal match (no regex escaping)
- `-i` / `--ignore-case`, `-S` / `--smart-case` (case-insensitive if pattern is all lowercase)
- `-w` / `--word-regexp` — whole-word match; `-x` — whole-line match
- `-v` / `--invert-match` — non-matching lines
- `-e PAT` — multiple patterns (OR) or patterns starting with `-`
- `-P` / `--pcre2` — enable look-around and backreferences
- `-U` / `--multiline` — match across newlines (add `--multiline-dotall` or `(?s)` so `.` matches `\n`)

### Filtering
- `-t TYPE` / `-T TYPE` — include / exclude file type (e.g. `-t ts`, `-T json`)
- `-g GLOB` — include or exclude (`!`) gitignore-style glob; overrides ignore rules; later flags win
- `--iglob GLOB` — case-insensitive glob
- `-.` / `--hidden` — include hidden files/dirs
- `--no-ignore` — ignore `.gitignore` / `.ignore` / `.rgignore`
- `-u` / `-uu` / `-uuu` — `-u` = `--no-ignore`, `-uu` = +`--hidden`, `-uuu` = +`--binary`
- `-d N` / `--max-depth N` — limit directory depth
- `-L` / `--follow` — follow symlinks

### Output
- `-l` / `--files-with-matches` — print matching file paths only
- `--files-without-match` — print files with no matches
- `-c` / `--count` — match count per file
- `-o` / `--only-matching` — print matched text only
- `-n` / `-N` — force / suppress line numbers; `--column` for 1-based column
- `-A N`, `-B N`, `-C N` — after / before / surrounding context lines
- `-m N` / `--max-count N` — stop after `N` matching lines per file
- `--no-heading` — `path:line:text` per line (default when piped)
- `--json` — JSON Lines output

## Gotchas

- **Pattern starts with `-`:** use `rg -e -foo` or `rg -- -foo`.
- **Unexpected stdin:** if stdin is a pipe/file, `rg` searches stdin; pass `.` explicitly (`rg pat .`) to search the directory.
- **Directory globs:** `-g foo` won't match files inside `foo/`; use `-g 'foo/**'`.
- **Hidden files include `.git`:** pair `-.` with `-g '!.git'`.
- **Multiline `\n`:** forbidden without `-U`; with `-P` without `-U`, `\n` silently fails to match.
