# Contributing to Kyros open source

Thanks for taking the time. This guide applies to every public repository of
[Kyros Software](https://github.com/kyros-software) that does not have a `CONTRIBUTING.md` of its own.
When a repository has one, that one wins: read it first, it says how to build and test that project.

## Before you start

- **Security problems do not go in issues.** Follow [SECURITY.md](https://github.com/kyros-software/.github/blob/main/SECURITY.md).
- Search the existing issues, open and closed. A thumbs-up on an existing issue helps us more than a
  duplicate.
- English is preferred so everyone can follow. If you are more comfortable in Spanish, write in
  Spanish: we are a Spanish company and will answer you.

## Reporting a bug

Open an issue with the **Bug report** form. What makes a bug fixable:

- The exact version (`--version`, the release tag or the commit).
- Your operating system and version, and anything else the project depends on (shell, terminal,
  browser, Claude Code version).
- The smallest set of steps that reproduces it, what you expected and what happened instead.
- Logs or output, **with secrets removed**: tokens, cookies, keys, internal hostnames.

If we cannot reproduce it, we will ask. An issue waiting for your answer is labelled `needs-info`
and is closed after 30 days without one; you can reopen it at any time.

## Asking for a feature

Open an issue with the **Feature request** form. Start with the problem you have, not the solution
you imagine: a good problem statement often has a simpler answer than the first idea. Tell us what
you do today to work around it.

## Pull requests

1. **For anything beyond a typo or a small fix, open an issue first** and wait until it is labelled
   `accepted`. It saves you from writing code we cannot merge.
2. Branch from the default branch (`main` unless the repository says otherwise) and keep the pull
   request to one change. Several unrelated changes are several pull requests.
3. Run the project's tests before you push. The repository's own README or `CONTRIBUTING.md` says
   which command; if it does not say, the CI workflow does.
4. Write commits in English with [Conventional Commits](https://www.conventionalcommits.org/):
   `fix(cli): …`, `feat(island): …`, `docs: …`. The subject says *what changes*, the body says *why*.
5. Update the `CHANGELOG.md` under `Unreleased` if the change is visible to users.
6. Fill in the pull request template. A maintainer reviews it; expect questions, they are part of the
   work, not a judgement of it.

### Code written with AI assistants

Welcome, under the same rule as any other code: **you are its author**. You have read every line,
you understand it, you have run it and the tests pass. Say in the pull request that an assistant was
involved. A pull request that the author has clearly not read will be closed.

## Licence of your contribution

Each repository has a `LICENSE` file (MIT for most of them). By sending a contribution you agree
that it is published under that same licence. There is no separate agreement to sign.

## Conduct

Everyone taking part follows the [Code of Conduct](https://github.com/kyros-software/.github/blob/main/CODE_OF_CONDUCT.md).

## How we work

How issues are triaged, what each label means and how releases are made is written in
[docs/maintaining.md](https://github.com/kyros-software/.github/blob/main/docs/maintaining.md), so you can see where your issue is and what happens next.
