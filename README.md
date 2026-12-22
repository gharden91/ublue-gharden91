# Documentation

Most commits are made with Claude Code's assistance. This image's own customizations, decisions, and workflows are documented in [`docs/`](./docs/):

- [Local build & testing](./docs/local-testing.md) — how to build and test the image locally.
- [Updating, pinning and rolling back](./docs/updates-and-rollback.md) — `rpm-ostree` basics for a machine running this image.
- [PlasmaZones](./docs/plasmazones.md) — install approach, decisions, and maintenance.
- [PowerShell 7](./docs/powershell.md) — install approach, decisions, and how to bump the version.
- [Microsoft Edge](./docs/edge.md) — native RPM in `/opt`; why `/opt` is a real directory.
- [Discord](./docs/discord.md) — official RPM, deliberately unpinned, and why rebuild cadence matters.
- [VLC](./docs/vlc.md) — negativo17 fedora-multimedia install, why not RPM Fusion.
- [Fonts / color emoji](./docs/fonts.md) — resolved: emoji tofu in Chromium apps was a stale per-user font cache.

# Based on

Forked from [ublue-os/image-template](https://github.com/ublue-os/image-template).
We do **not** rebase or merge from the template — the histories are unrelated
and our customizations have diverged; worthwhile upstream changes are ported by
hand. See [ADR-202608042137](./docs/decisions/202608042137-no-automated-template-sync.md).

## image-template

This repository is meant to be a template for building your own custom [bootc](https://github.com/bootc-dev/bootc) image. This template is the recommended way to make customizations to any image published by the Universal Blue Project.

## Community

If you have questions about this template after following the instructions, try the following spaces:
- [Universal Blue Forums](https://universal-blue.discourse.group/)
- [Universal Blue Discord](https://discord.gg/WEu6BdFEtp)
- [bootc discussion forums](https://github.com/bootc-dev/bootc/discussions) - This is not an Universal Blue managed space, but is an excellent resource if you run into issues with building bootc images.
