# ADR-202612212253: Trust the `phosphorworks` org as PlasmaZones' upstream, on the maintainer's word

- **Status:** Accepted
- **Date:** 2026-12-21
- **Scope:** plasmazones
- **Shipped in:** #94

## The question

`phosphor-works` vanished from GitHub on 2026-12-07. A day later
`phosphorworks`, one hyphen different, appeared with copies of every repo, and
was reported as an impersonation. Its RPMs are unsigned and run their install
scripts as root in our build. Do we install from it?

## What we chose

Yes. The maintainer's own GitHub account, which predates both orgs, confirmed
that GitHub locked the old one and that they were moving. The same account
publishes the releases in the new org. Both depend on control of that account,
which is what we were already trusting. The evidence is in
[plasmazones.md](../plasmazones.md#where-upstream-lives).

It isn't airtight. A checksum difference in the v3.5.5 source archive was
reported and never explained. We use neither that version nor source archives.

This stays within ADR-0005 (pinned GitHub release RPM); only the owner changed.

## What we turned down

| Option | Why not |
|---|---|
| Trust it because the code and commit history match | A copy has those too, and git author names can be forged. |
| Stay switched off until the checksum is explained | Nobody has answered since the report was closed, and it concerns a file we don't use. |
| Use the maintainer's COPR instead | Same maintainer, so no more trustworthy, and it reopens the version-pinning problem ADR-0005 solved. |

## What would change our mind

- The maintainer disowns `phosphorworks`, or releases there start coming from
  another account without an announcement from `fuddlesworth`.
- The checksum difference turns out to be tampering.
- Upstream starts signing its RPMs. Then verify the signature instead.
