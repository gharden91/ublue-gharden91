# ADR-202612090100: Switch PlasmaZones off with a Containerfile flag while its upstream is unreachable

- **Status:** Reversed by [ADR-202612212253](202612212253-trust-phosphorworks-org.md): PlasmaZones is back on; the switch itself stays
- **Date:** 2026-12-09
- **Scope:** plasmazones
- **Shipped in:** #88

## The question

On 2026-12-07 the `phosphor-works` GitHub org started returning 404: the
PlasmaZones repo, its releases, and the org page. There was no rename
redirect. Every scheduled build has failed since then at the release-RPM
download in `build.sh`, so the image stopped updating. We had no other source
to switch to. The question was how to get builds green again without making
PlasmaZones hard to bring back.

PlasmaZones wasn't doing anything on the last good image anyway. That image
ran KWin 6.8.4, and the pinned 3.5.5-r3 plugin embeds 6.8.3, so the effect was
inert (#85). Dropping it costs users nothing they currently have.

## What we chose

An explicit switch, `ARG PLASMAZONES_ENABLED=0`, in the `Containerfile`, passed
to `build.sh`. The install block and its KWin-skew check stay as **live code**
inside `if [[ "${PLASMAZONES_ENABLED:-0}" == "1" ]]`. The release host is pulled
out into `PLASMAZONES_REPO`, so pointing at a new location is a one-line change.
`check-drift.sh` reads the same Containerfile ARG and skips the PlasmaZones
version and KWin-skew checks while it is off.

The switch follows the `BAZZITE_VERSION` pattern (ADR-202608222345): a
reviewed Containerfile edit with no repo-variable override. `PLASMAZONES_VERSION`
*can* be set by a repo variable, which nobody reviews and which applies to
every branch at once. If "off" meant an empty version, a stale repo variable
could quietly turn it back on. `just build` forwards `PLASMAZONES_ENABLED` from
the environment for local test builds only; CI never sets it.

ADR-0005 (install from a pinned GitHub release RPM) and ADR-202611251200
(pin the full tag) still describe *how* PlasmaZones is installed when it's on.
This record suspends the install; it doesn't replace them.

## What we turned down

| Option | Why not |
|---|---|
| Comment the block out | Commented code isn't syntax-checked and rots. The `-rN` tag parsing and skew check are fiddly enough that we want them still working on the day we flip back. |
| Delete it, rely on `git log` to restore | Restoring means finding and reverting a diff that also touched docs, the drift script and the Justfile. A flag makes coming back one line. |
| "Off" = empty `PLASMAZONES_VERSION` | A repo variable can override it, unreviewed and on every branch at once (see `docs/plasmazones.md`). A stale variable would silently re-enable a download that 404s. |
| Let the download soft-fail (`|| true`) | Turns a loud failure into a silent one. Nobody would notice when upstream comes back, or that the image quietly stopped shipping it. |
| Switch to the `fuddlesworth/PlasmaZones` COPR now | Untested from here (COPR wasn't reachable from the session that made this call). It reopens ADR-0004/0005, and it would still ship a plugin that's inert on KWin 6.8.4. Tracked in #90 as one option. |

## What would change our mind

- PlasmaZones has a reachable release source again with a build for the base
  image's KWin. Then flip the flag back on (#90). That just reverses this
  record's effect, so no new decision is needed, unless the source is a
  different channel (COPR, OBS, a renamed project), which supersedes ADR-0005.
- Upstream is confirmed gone for good. Then delete the block, the flag and the
  drift checks outright, in a record that supersedes this one.
- We drop KDE Plasma as the base, which makes PlasmaZones moot either way.
