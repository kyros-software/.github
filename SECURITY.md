# Security policy

This policy applies to every public repository of [Kyros Software](https://github.com/kyros-software)
that does not have a `SECURITY.md` of its own.

## Reporting a vulnerability

**Please do not open a public issue, discussion or pull request for a security problem.**

Report it privately, in one of these two ways:

1. **GitHub private vulnerability reporting** (preferred): in the affected repository, go to the
   **Security** tab and press **Report a vulnerability**. Only you and the maintainers see it, and
   we can fix it together in a private fork before anything is published.
2. **Email**: info@kyros-software.com, with `SECURITY` in the subject.

Include what you would want to receive yourself:

- The affected repository and version (release tag or commit).
- What an attacker can do, and under which conditions (local user, other process of the same user,
  a web page, the network…).
- Steps or a proof of concept that reproduce it.
- Whether you have told anyone else, and any date you plan to publish.

## What happens next

- We acknowledge your report and tell you whether we can reproduce it.
- We agree with you on a fix and a date to publish it. We will credit you in the advisory and the
  changelog unless you prefer not to be named.
- Fixes go into a new release; the advisory is published when users can update.

We are a small team: we answer every report, but not always on the same day.

## Supported versions

Only the **latest release** of each project receives security fixes. If you are on an older one,
please update before reporting, and tell us if the problem is still there.

## Scope

In scope: the code in our public repositories and the releases we publish from them.

Out of scope: problems in third-party dependencies that are already public (report them upstream;
tell us if our use makes them worse), and anything that needs an attacker who already controls your
user account, unless our software gives them something they did not have.
