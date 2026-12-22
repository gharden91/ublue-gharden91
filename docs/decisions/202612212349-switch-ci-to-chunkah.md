# ADR-202612212349: Rechunk with chunkah in CI, pinned by digest and guarded by a label check

- **Status:** Accepted
- **Date:** 2026-12-21
- **Scope:** repo
- **Supersedes:** ADR-202612212058
- **Shipped in:** #96

## The question

ADR-202612212058 held CI on `ostree-rechunk` until someone showed that chunkah
keeps our base-provenance labels (#51). It does, so do we now follow upstream?

## What we chose

Yes. `build.yml` calls `just rechunk`. Running that recipe on the published
`latest` image (base `45.20261221`) showed:

- **Labels:** all kept except `ostree.commit` and `ostree.final-diffid`, which
  the recipe removes on purpose because they describe ostree data it strips.
- **Files:** all 294,937 paths outside `/sysroot` identical in content, mode,
  owner and xattrs.
- **Import:** the image's own bootc 1.17.1 pulled it into an ostree repo and
  wrote a commit. That is the import an update does, not a boot.
- **Time:** 3m40s on a GitHub runner, against 11m20s for the rpm-ostree step on
  the previous PR's run.

It is also already in our base: every layer of the published
`bazzite-dx:stable-45` carries chunkah's annotations. Bazzite switched on
2026-10-14 and Aurora on 2026-06-09. We haven't booted our own result.

Two guards come with it. chunkah is pinned by digest, because it rewrites every
image we publish. And `just check-provenance-labels` runs right after the
rechunk and fails the build if a label is missing (#33), whichever rechunker is
in use.

## What we turned down

| Option | Why not |
|---|---|
| Keep tracking `chunkah:latest`, as upstream does | A bad release would reach machines through the next nightly build with no diff to blame. |
| Delete `ostree-rechunk` | It takes the same arguments, so it is a one-word fallback. Upstream still ships it too. |
| Compare labels before and after instead of checking three keys | A rechunker may legitimately drop its own labels, so a full comparison needs an allowlist. The three keys are the ones we depend on. |

## What would change our mind

- A machine fails to update to, or boot, a chunkah-built image, or updates get larger.
- chunkah goes unmaintained. Go back to `ostree-rechunk`.
