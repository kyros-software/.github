# Publication check

Fails when a git repository would publish something that is internal to Kyros. Every public Kyros
repository runs it in CI, and it must pass before a repository is made public.

## What it checks

In every tracked text file (`git grep`, so ignored files never count):

| Rule | Fires on |
|---|---|
| `home-path` | a home directory with a real user name, such as `/Users/alice/`, or the same home as Claude Code encodes it in its project folders (`-Users-alice-dev`). Placeholders (`/Users/you/`, `/home/runner/`, `/home/<user>/`) and URL paths (`example.edu/home/x/`) pass |
| `tracker-ref` | a reference to the internal work tracker: `T` followed by 3 or 4 digits, such as `T327` or `T327#4` |
| `provenance-mark` | the provenance marks of the internal docs: `[medido]`, `[doctrina]`, `[hipotesis]` |
| `private-key` | a `-----BEGIN ... PRIVATE KEY-----` block |
| `private` | the private patterns (below). The match is never printed |
| `deny` | the extra patterns of the repository's `.publication-check` |

On the paths of tracked files:

| Rule | Fires on |
|---|---|
| `internal-folder` | `diseno/`, `.claude/settings.local.json`, `CLAUDE.local.md` |
| `credential-file` | `.env` and `.env.*`, `id_rsa`, `id_ecdsa`, `id_ed25519`, `credentials.json`, `*.pem`, `*.key`, `*.p12`, `*.pfx`, `*.keychain`. `.env.example`, `.env.sample` and `.env.template` pass |

With `--history` it also reads every commit of every branch: the lines each one added, the commit
messages and every file name that ever existed. **What is in the history is published too**, even if
it is no longer in the tree.

## Private patterns

Client names, tax ids, internal hostnames, names of internal tools: the patterns that must never appear in a public repository
can never be written in one either, this one included. They live outside, one extended regex per line
(case-insensitive, `#` for comments), and reach the check in one of three ways:

- `--private FILE` or the `PUBLICATION_CHECK_PRIVATE` variable pointing to the file, on a laptop;
- the `PUBLICATION_CHECK_PRIVATE_PATTERNS` variable with the patterns themselves;
- in CI, an organization secret of the same name passed to the action (below).

## Exceptions: `.publication-check`

A repository can declare its exceptions in a `.publication-check` file at its root:

```
# Test fixtures that need a fake user path.
ignore-path tests/fixtures/**
# A test that checks we reject "/Users/alice/" on purpose.
ignore-line rejects .*/Users/alice/
# Something only this repository must never publish.
deny drive\.sock
```

Every exception carries a comment that says why. The file itself is not checked.

## Running it

On a laptop, from the repository to check:

```sh
path/to/check.sh                       # the tree
path/to/check.sh --history             # the tree and every commit
path/to/check.sh --private ~/patterns  # with the private patterns
path/to/check.sh --self-test           # every rule fires on a planted case
```

It needs only `bash` (3.2 or later, so the one in macOS works), `git` and the usual `grep`, `sed`
and `cut`. Exit code 0 is clean, 1 is findings, 2 is a usage or environment error.

In CI, in any Kyros repository:

```yaml
jobs:
  publication:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0   # only needed with history: "true"
      - uses: kyros-software/.github/publication-check@main
        with:
          history: "true"
          private-patterns: ${{ secrets.PUBLICATION_CHECK_PRIVATE_PATTERNS }}
```

Findings appear as annotations on the files and lines that caused them.

## Why `--self-test`

A check that finds nothing can mean a clean repository or a broken check. `--self-test` plants one
case of every rule, and of every exception, in a scratch repository and fails unless each one is
caught or let through as it should be. CI runs it before the check itself.
