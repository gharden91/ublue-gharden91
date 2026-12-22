# ADR-202612212058: Stay on rpm-ostree rechunking until chunkah is shown to keep our labels

- **Status:** Superseded by ADR-202612212349
- **Date:** 2026-12-21
- **Scope:** repo
- **Shipped in:** *nothing shipped*, a decision not to act yet

## The question

On 2026-12-12 `ublue-os/image-template` made chunkah its default CI rechunker
([`3f57ac28`](https://github.com/ublue-os/image-template/commit/3f57ac2815cc499b3895f6d5cb4c24e1e128cebf)),
citing faster CI, better layer reuse and wide adoption. We already carry the
same `rechunk` recipe (#47) but call `ostree-rechunk`. Do we follow?

## What we chose

Not yet. `build.yml` keeps calling `ostree-rechunk`. Nobody has run chunkah on
our image to see whether the base-provenance labels survive (#51), and nothing
in CI would catch their loss (#33). The rpm-ostree rewrite dropped them silently
once already (ADR-202608230454). Upstream still ships `ostree-rechunk`, so
waiting costs only build time.

The switch itself looks worthwhile and is tracked in #93.

## What we turned down

| Option | Why not |
|---|---|
| Switch now, as upstream did | Every published image could lose its provenance labels with a green build. |
| Reject chunkah for good | No evidence against it. Upstream's reasons apply to us too. |

## What would change our mind

- #51 shows the labels survive `just rechunk`, or the recipe is fixed so they do.
- Upstream drops `ostree-rechunk`, or it breaks on a new runner or rpm-ostree.
