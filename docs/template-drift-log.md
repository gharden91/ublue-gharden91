# Upstream template drift log

A single running ledger of every [`ublue-os/image-template`](https://github.com/ublue-os/image-template)
commit this repo has reviewed for drift (per
[ADR-202608042137](decisions/202608042137-no-automated-template-sync.md): no
auto-merge, substantive changes get read and ported by hand). **Edited in
place, append-only** — a new row per commit reviewed, oldest first, never
reordered or deleted.

This is not a replacement for the [decision records](decisions/) — a range
that includes a real behavioral change still gets its own dated ADR laying
out the full reasoning (see
[ADR-202608230207](decisions/202608230207-review-template-range-aug2026.md)
for the worked example). This table is the flat index across *all* of those
ADRs plus every commit that was skipped without needing one: check here first
for "have we already looked at this commit," then follow the **ADR/Issue**
column for the *why* on anything more than a one-line dependency-bump skip.

## How this gets updated

`.github/scripts/check-drift.sh`'s template-drift check lists every commit in
the baseline→head range in its report (see its "Doing the review" section).
When reviewing a reported range:

1. Add one row per commit below (or one row per *group* of commits that are a
   single continuous rewrite — see the log's own entries for the pattern).
2. Substantive changes get their own issue (port) or a one-line reason
   (skip), same as always — the row here just indexes that decision, it
   doesn't replace filing it.
3. A range worth explaining in depth still gets an ADR; link it in this
   table's **ADR/Issue** column rather than duplicating its reasoning here.
4. Advance `.github/template-drift-baseline` once every commit in the range
   has a row.

## Log

| Commit | Date | File(s) | What it did | Decision | ADR/Issue |
|---|---|---|---|---|---|
| [`57faa3ae`](https://github.com/ublue-os/image-template/commit/57faa3aea4a46e0a12a82e956c117b5373c2bc9f) | 2026-08-01 | `Justfile`, `README.md` | Replace `#!/usr/bin/bash` shebangs with `#!/usr/bin/env bash`; drop hardcoded `/usr/bin/{sudo,find,numfmt}` for `$PATH` lookups; add a "Required Utilities" README section. | **Ported** directly (zero-behavior-change) | PR #46, [ADR-202608230207](decisions/202608230207-review-template-range-aug2026.md) |
| [`b6ae7043`](https://github.com/ublue-os/image-template/commit/b6ae70437f2471cf139a3508e5d2e0b96a1ee8aa) | 2026-08-01 | `build.yml` | cosign v2.6.3 → v3.1.2 with `--new-bundle-format=false --use-signing-config=false` so rpm-ostree can still verify the signature. | **Ported** | #36, merged via PR #41, [ADR-202608230207](decisions/202608230207-review-template-range-aug2026.md) |
| [`715d4b2d`](https://github.com/ublue-os/image-template/commit/715d4b2d29ed6a717396b23e145f7a64db11a4c0) → [`94e9423c`](https://github.com/ublue-os/image-template/commit/94e9423c7b3167370f7a0b680959edff6bd081c1) | 2026-08-01 – 2026-08-09 | `Justfile` | `rechunk` (chunkah) recipe: env-var config → mounted config file + `oci:` dir output (avoids an env-var size overflow), then a follow-up un-setting `SOURCE_DATE_EPOCH`. | **Ported** (final shape; dormant recipe) | #47, merged via PR #48, [ADR-202608230207](decisions/202608230207-review-template-range-aug2026.md) |
| [`ac6ef404`](https://github.com/ublue-os/image-template/commit/ac6ef404abe50fd2e401614268b2cef8c6e054f6) | 2026-08-01 | `build.yml` | `docker/login-action` v4.5.0 → v4.5.1 (digest bump). | **Skipped** — Renovate-managed here, already ahead at v4.6.0 | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |
| [`a18ae9b5`](https://github.com/ublue-os/image-template/commit/a18ae9b5ce6429bbb25a99e25dc59afbf836dde9) → [`3430fb69`](https://github.com/ublue-os/image-template/commit/3430fb692292cc1aec6c134913816bfc42094c81) → [`b9783f6a`](https://github.com/ublue-os/image-template/commit/b9783f6a1e2d320fec09cf76430f723ed44984b2) | 2026-08-03 – 2026-08-18 | `Justfile`, `build.yml` | `ostree-rechunk`: use the local image instead of pulling `fedora-bootc`, drop the root requirement entirely, then swap an oci-archive round-trip for direct containers-storage writes (perf). `build.yml` drops `sudo` wrapping on steps that no longer need it. | **Ported** (final shape; found and fixed a real label-loss bug in verification — see ADR-202608230454) | #45, merged via PR #48, [ADR-202608230207](decisions/202608230207-review-template-range-aug2026.md) |
| [`dcafc268`](https://github.com/ublue-os/image-template/commit/dcafc2683b720b55ae51b3e33f24160aeeda4e80) | 2026-08-09 | `README.md` | Typo fix, `[jq])(url)` → `[jq](url)`. | **Skipped** — our README no longer carries that section | [ADR-202608230207](decisions/202608230207-review-template-range-aug2026.md) |
| [`d95b282b`](https://github.com/ublue-os/image-template/commit/d95b282bd679b897ecb334eec5a589a5e2ae701c) | 2026-08-27 | `build.yml`, `build-disk.yml` | `runs-on` bumped `ubuntu-24.04` → `ubuntu-26.04` (`-arm` variant too), working around podman-upgrade breakage on the 24.04 runner image. | **Ported** — real runner-OS change, not a Renovate-managed digest bump | #54 |
| [`7e97f6ee`](https://github.com/ublue-os/image-template/commit/7e97f6ee047f031561343040148a983049ec3f4d) → [`1dd3b656`](https://github.com/ublue-os/image-template/commit/1dd3b656c4eb99dea9fbf9bd8210a754bd94adab) | 2026-09-04 – 2026-09-05 | `Containerfile` | Template's `bazzite:stable` base pin unpinned from a digest back to the floating tag, then re-pinned to a newer digest — churn around keeping their own digest pin current. | **Skipped** — we don't follow this pattern at all; our base is pinned to a Fedora-versioned tag (`bazzite-dx:stable-44`), not a floating tag or a digest, precisely to avoid this kind of drift (ADR-0003, ADR-202608222345) | [ADR-0003](decisions/0003-pin-base-to-fedora-versioned-tag.md) |
| [`9bd722c5`](https://github.com/ublue-os/image-template/commit/9bd722c57a48d14c1c5986870d91d534b1aba09c) | 2026-09-05 | `build-disk.yml` | Bump `ublue-os/remove-unwanted-software` action past `v9`, which breaks on `ubuntu-26.04` runners; no `v10` tag was ever cut so Renovate can't see the newer commit as an update. | **Ported** — `build-disk.yml` moved to `ubuntu-26.04` in #56 but this action wasn't bumped alongside it; `build.yml` already carried the newer digest | #60 |
| [`53f13303`](https://github.com/ublue-os/image-template/commit/53f13303b25101c8aec72f17e58c15e4bdb4268f) | 2026-10-12 | `Containerfile`, `renovate.json5` | Follow-up to `7e97f6ee`: un-pin the template's demo `bazzite:stable` base from a digest for good, and add a Renovate rule (`pinDigests: false`, matching only `ghcr.io/ublue-os/bazzite`) so it isn't re-pinned. | **Skipped** — same reasoning as `7e97f6ee`→`1dd3b656`: our base is the Fedora-versioned `bazzite-dx:stable-${BAZZITE_VERSION}`, never digest-pinned, and the Renovate rule's package name doesn't match `bazzite-dx` anyway | [ADR-0003](decisions/0003-pin-base-to-fedora-versioned-tag.md) |
| [`b2bd956d`](https://github.com/ublue-os/image-template/commit/b2bd956d5879c554a3f2f57917683cb768d55608) | 2026-10-27 | `build.yml` | `docker/login-action` v4.5.1 → v4.7.0 (digest bump). | **Skipped** — bot-managed here; already at the same v4.7.0 digest via PR #67 | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |
| [`72e9b7c2`](https://github.com/ublue-os/image-template/commit/72e9b7c2fc9bf5a1ba642f99b6d12d7e70de96d9) | 2026-10-28 | `build-disk.yml` | `actions/upload-artifact` v7.0.1 → v7.0.2 (digest bump). | **Skipped** — bot-managed here; already at the same v7.0.2 digest via PR #66 | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |
| [`65e6ee91`](https://github.com/ublue-os/image-template/commit/65e6ee91d4e510922ce34769d9f731dd2c5fa43c) | 2026-11-05 | `build.yml` | `docker/login-action` v4.7.0 → v4.8.0 (digest bump). | **Skipped** — a `uses:` ref Dependabot tracks here; it will propose the same bump on its weekly run | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |
| [`93199815`](https://github.com/ublue-os/image-template/commit/931998155a86d688c49f889091e9e0a394e66391) | 2026-11-05 | `build.yml` | `sigstore/cosign-installer` action v4.1.2 → v4.1.3 (digest bump). | **Skipped** — a `uses:` ref Dependabot tracks here; it will propose the same bump on its weekly run | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |
| [`7d6f8495`](https://github.com/ublue-os/image-template/commit/7d6f8495835d79d841f0cebcce1d17001bb6894a) | 2026-11-05 | `build.yml` | cosign **binary** `cosign-release:` v3.1.2 → v3.1.4. | **Ported** — an action *input*, not a `uses:` ref, so Dependabot can't see it; upstream's Renovate caught it, ours never ran (#76) | #75, merged via PR #78 |
| [`85f762c8`](https://github.com/ublue-os/image-template/commit/85f762c8ea4fb2c31a3f134eec41f2f66ae6ffff) | 2026-11-29 | `build.yml` | `sigstore/cosign-installer` action v4.1.3 → v4.1.4 (digest bump). | **Skipped**: a `uses:` ref Dependabot tracks here, already at the same v4.1.4 digest via PR #86 | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |
| [`d0875c37`](https://github.com/ublue-os/image-template/commit/d0875c37fb10b251854f5ced7ab8e46c5a29bf79) | 2026-11-29 | `build.yml` | cosign **binary** `cosign-release:` v3.1.4 → v3.1.5. | **Ported**: an action *input*, which Dependabot can't see | #87 |
| [`3f57ac28`](https://github.com/ublue-os/image-template/commit/3f57ac2815cc499b3895f6d5cb4c24e1e128cebf) | 2026-12-12 | `build.yml`, `README.md` | Make chunkah (`just rechunk`) the default CI rechunker; keep `ostree-rechunk` as legacy. | **Not ported yet**: chunkah is unverified for our provenance labels (#51); the switch is tracked in #93 | #93, [ADR-202612212058](decisions/202612212058-stay-on-rpm-ostree-rechunk.md) |
| [`43906e4e`](https://github.com/ublue-os/image-template/commit/43906e4ec4cf82ab4d0f03dddad41bd229808cc1) | 2026-12-15 | `README.md` | Replace a retired `base-main` image in the docs. | **Skipped**: README only, and ours no longer carries that section | [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md) |

> **Before `57faa3ae`:** [ADR-202608042137](decisions/202608042137-no-automated-template-sync.md)
> (2026-08-04) and [issue #19](https://github.com/gharden91/ublue-gharden91/issues/19)
> record an earlier, pre-tooling manual diff against the template that
> surfaced the same cosign v2→v3 migration and the `ostree-rechunk` fix by
> reading `build.yml`/`Justfile` directly rather than walking a commit range
> — no baseline commit was recorded at that point to anchor specific hashes
> to, so this log starts at the first commit the `.github/template-drift-baseline`
> mechanism actually tracked.
