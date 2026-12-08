# How we work

How an issue moves from "opened" to "released" in Kyros open-source repositories, so that anyone can
tell where their report is and what comes next. A repository may add to this in its own docs; it does
not contradict it.

## The life of an issue

```
opened --> needs-triage --> accepted --> pull request --> merged --> released
                |
                +--> needs-info --> (30 days without an answer) --> closed, reopenable
                +--> duplicate  --> closed, linked to the original
                +--> wontfix    --> closed, with the reason written in the issue
```

1. **Opened.** The forms add `needs-triage` and a type (`bug` or `feature`).
2. **Triage.** A maintainer reads it, reproduces bugs, and leaves it in exactly one of these states:
   - `accepted`: we want it. If nobody on the team is taking it, it also gets `help wanted`, and
     `good first issue` when it is small and well described.
   - `needs-info`: we need something from the reporter. The question is in the issue.
   - closed as `duplicate` or `wontfix`, **always with the reason in a comment**.
   Removing `needs-triage` is what marks an issue as triaged.
3. **Work.** Whoever takes it says so in the issue, to avoid two people doing the same thing. The
   maintainers also track accepted work internally; when they pick an issue up, the issue says so.
4. **Pull request.** Linked to the issue (`Fixes #123`). It needs green CI and a maintainer's review.
   Maintainers follow the same rule: no direct pushes to the default branch for changes that users
   can see.
5. **Released.** The issue is closed by the merge and the change ships in the next release.

`blocked` means waiting on something outside the issue (an upstream fix, a decision); the issue says
what. `question` is for issues that are not yet a bug or a feature; triage turns them into one or
answers and closes them.

## Labels

The same set in every repository, defined in
[labels.json](https://github.com/kyros-software/.github/blob/main/labels.json). GitHub does not
inherit labels, so a new repository gets them with
[scripts/sync-labels.sh](https://github.com/kyros-software/.github/blob/main/scripts/sync-labels.sh).
A repository may add labels of its own (for example, one per area); it does not rename these.

## Versions and releases

- [Semantic Versioning](https://semver.org/): `MAJOR.MINOR.PATCH`. Before `1.0.0`, a minor version
  may break things, and the changelog says how.
- Every repository keeps a `CHANGELOG.md` in the
  [Keep a Changelog](https://keepachangelog.com/) format. Changes go under `Unreleased` in the same
  pull request that makes them.
- A release is: move `Unreleased` to the new version with its date, bump the version where the
  project declares it, commit `chore(release): X.Y.Z`, tag `vX.Y.Z` (annotated), push the tag, and
  publish a GitHub release whose notes are that changelog section.
- Plugins listed in the [Kyros marketplace](https://github.com/kyros-software/plugins) are pinned to a
  tag. Updating the catalog to the new tag is part of the release.

## Before a repository goes public

Every public repository runs the
[publication check](https://github.com/kyros-software/.github/tree/main/publication-check) in its CI,
and it must pass locally before the repository is made public. It fails if the published tree carries
anything that is internal to Kyros: paths from a developer's machine, references to the internal
tracker, internal folders, key or credential files, and the private patterns we keep out of every
repository. Its README says what it checks and how to run it.

The checklist for making a repository public:

1. `LICENSE` (it is never inherited), `README.md` and `CHANGELOG.md` exist.
2. The publication check passes on the tree **and on the history** (`--history`): what is in the
   history is published too.
3. Labels are synced, private vulnerability reporting is on, and the default branch is protected.
4. A maintainer who did not write the repository has read the README as a newcomer would.

## Languages

Commits, issues, pull requests and documentation in public repositories are written in English. The
code follows the convention of each project, which its own README states. Reporters may write in
Spanish; we answer in the language they used.
