# Documentation

Notes on this image's customizations, decisions, and workflows.

**How knowledge is organised here** (full map in [`../CLAUDE.md`](../CLAUDE.md)):
these pages are *durable reference* — how each customization works, its
constraints, and the war stories. They are **edited in place, never dated**; a
page describing old behavior is worse than no page, so delete what stopped being
true. *Why* a choice was made (and what was turned down) lives as an immutable
record in [`decisions/`](./decisions/) — read those before re-opening a
settled call. *Open work* lives only in
[GitHub Issues](https://github.com/gharden91/ublue-gharden91/issues), never as a
"next steps" section in a doc.

- [decisions/](./decisions/) — immutable decision records (ADRs): why this and not that.
- [local-testing.md](./local-testing.md) — how to build and test the image locally.
- [verifying-changes.md](./verifying-changes.md) — what counts as verified: the tier ladder (container < VM boot < real hardware) and the boot-test rule.
- [provenance.md](./provenance.md) — which Bazzite an image was built on: the base-image labels and how to read them (registry, running system, local build).
- [plasmazones.md](./plasmazones.md) — PlasmaZones install: intent, decisions, and maintenance.
- [powershell.md](./powershell.md) — PowerShell 7 install: intent, decisions, and maintenance.
- [edge.md](./edge.md) — Microsoft Edge: native-RPM install and why `/opt` is a real directory.
- [discord.md](./discord.md) — Discord: official RPM, deliberately unpinned, and why rebuild cadence matters.
- [vlc.md](./vlc.md) — VLC: negativo17 fedora-multimedia install, why not RPM Fusion.
- [fonts.md](./fonts.md) — color emoji: resolved; the tofu was a stale per-user `fontconfig` cache, not the image.
- [template-drift-log.md](./template-drift-log.md) — every upstream template commit reviewed for drift: what it did, ported or skipped, and why.

## Maintenance Watchlist

This image is built on top of `ghcr.io/ublue-os/bazzite-dx:stable-45`, a moving
target maintained upstream. The items below are things that can break
silently — the build still succeeds, but the customization stops doing what
it's supposed to — because the base image changed underneath us. Check these
periodically, and especially whenever bumping the base image tag or after a
build starts behaving oddly.

**Five of these are checked for you** (the two PlasmaZones checks only while it is switched on). `.github/workflows/drift-check.yml`
runs weekly (and on demand via `workflow_dispatch`) and files or updates a
`drift-watch`-labeled issue when it finds: a new PlasmaZones release, a new
PowerShell release, the pinned PlasmaZones RPM no longer matching the base
image's KWin, the base Fedora version becoming stale (`stable-45` behind what
`stable` currently resolves to), or
[`ublue-os/image-template`](https://github.com/ublue-os/image-template)
touching a file this repo forked from it and now maintains by hand (see
ADR-202608042137) — tracked against a baseline commit in
`.github/template-drift-baseline` that a human advances after reviewing each
reported range and logging it in
[template-drift-log.md](./template-drift-log.md). See
[ADR-202608222309](decisions/202608222309-scheduled-drift-check-workflow.md)
for the full "what it watches and why." This check is also how bumps that
only upstream's Renovate proposes reach us: this repo runs Dependabot (for
`uses:` refs), not Renovate, so a pin like `cosign-release:` or `PWSH_VERSION`
moves only when a drift issue reports it and someone ports it
([ADR-202611092130](decisions/202611092130-dependabot-plus-drift-check-no-renovate.md)).
Everything else below is still a manual check.

**Run it yourself between scheduled runs**, e.g. right after noticing
upstream moved, or to hand a finding to a reviewer/agent immediately instead
of waiting for the next Monday:

```bash
GITHUB_TOKEN=$(gh auth token) bash .github/scripts/check-drift.sh /tmp/drift-report.md
bash .github/scripts/file-drift-issue.sh /tmp/drift-report.md   # prints the issue URL; no-op if the report is empty
```

`GITHUB_TOKEN`/`gh` matter here beyond issue-filing auth:

- `PWSH_VERSION` / `PLASMAZONES_VERSION` are GitHub repo variables
  (Settings > Actions > Variables), which only become env vars automatically
  inside a workflow run. A local run without a token (or with the env vars
  unset) falls back to fetching the repo variable directly via the API, and
  only falls back further to `build.sh`'s literal default if that also
  fails — so an authenticated `gh` gets you the same real pin CI checks
  against, not the stale default.
- The PlasmaZones/KWin-skew check reads the verdict from the most recent
  successful `build.yml` run's log (`gh run view --log`) rather than pulling
  the base image itself, so it needs `gh` on `PATH` and authenticated with
  read access to this repo's Actions runs — the same `gh` you already used
  for `GITHUB_TOKEN` above. When it finds skew, it also reads upstream's
  `kwin-baseline.json` assets to name the release to pin. When a newer
  PlasmaZones release exists, it says whether that release suits the image's
  KWin (see [plasmazones.md](./plasmazones.md#package-revisions--rn-tags)).

**Why `stable-45` and not the floating `stable` tag:** `bazzite-dx:stable`
tracks whatever Fedora release Bazzite currently ships, and jumps to the next
major version whenever upstream cuts over. PlasmaZones release assets are
built per Fedora version (`.fc44`, `.fc45`, …), so an unannounced Fedora bump
on `stable` could land before PlasmaZones has a matching build, breaking the
image build with no warning. Pinning to the version-suffixed tag (`stable-45`)
keeps the base image's Fedora version fixed until we deliberately choose to
move — see "Bumping the Fedora version" below.

Each customization's own doc has the full "Decisions"/"Maintenance" writeup;
this list is just the "what could rot" summary in one place.

### PlasmaZones (see [plasmazones.md](./plasmazones.md))

Can be switched off with `ARG PLASMAZONES_ENABLED=0` (ADR-202612090100). While
it's off, the drift check skips the PlasmaZones version and KWin-skew checks.

- **The pinned build still matches the base image's Qt.** Unlike KWin skew,
  this one fails the build: the RPM requires the private API of one Qt minor
  version (`Qt_6.12_PRIVATE_API` for 3.7.0). When Bazzite moves to a new Qt
  minor, expect the `dnf5 install` to fail until the pin moves too. See
  [plasmazones.md](./plasmazones.md#the-qt-version-constraint).
- **The pinned build still matches the base image's KWin.** The compiled KWin
  effect only loads under the exact KWin it was built against; on a mismatch
  it stays inert (with a desktop notification) even though the build succeeds.
  `build.sh` prints a `WARNING` in the build log when the installed plugin
  doesn't match the image's KWin — check for it after bumping
  `PLASMAZONES_VERSION` and whenever Bazzite moves to a new KWin point
  release. Expect to bump the pin shortly after each base-image KWin update.
- **New releases to pin.** `PLASMAZONES_VERSION` is pinned and does not
  auto-update. Check
  [PlasmaZones releases](https://github.com/phosphorworks/PlasmaZones/releases)
  periodically and bump the `PLASMAZONES_VERSION` repo variable. A KWin-only
  rebuild arrives as a package-revision tag (`v3.5.5-r3`), and that is what
  fixes skew. Pin the full tag, suffix included.
- **Release assets keep their current shape.** The download URL assumes a
  `plasmazones-<version>-<pkgrel>.fc<NN>.x86_64.rpm` asset per release, with
  `<pkgrel>` taken from the tag's `-rN` suffix (1 when there isn't one). If upstream
  renames assets or stops publishing Fedora RPMs, the build breaks outright.
- **Base image still ships KDE Plasma.** PlasmaZones is a KWin extension and
  is dead weight (or a build failure) on a non-Plasma desktop. Confirm
  `bazzite-dx` hasn't switched its default DE before/after a base image bump.
- **Upstream project is still maintained.** It's a single-maintainer project;
  if it goes stale or disappears, the build breaks outright. That happened on
  2026-12-07, when GitHub locked the `phosphor-works` org and it returned 404
  with no redirect. The project moved to
  [phosphorworks/PlasmaZones](https://github.com/phosphorworks/PlasmaZones)
  (no hyphen). If it vanishes again, switch PlasmaZones off rather than rip it
  out, and [check who owns](./plasmazones.md#where-upstream-lives) any
  replacement before pointing the build at it.

### Bumping the Fedora version

The `Containerfile`'s `FROM` line is pinned to
`ghcr.io/ublue-os/bazzite-dx:stable-${BAZZITE_VERSION}`, where
`BAZZITE_VERSION` is a build arg defaulting to `45` — specifically so it and
the PlasmaZones release RPMs stay on the same Fedora release. Before moving the
default to the next release (`46` or later):

1. Confirm the pinned PlasmaZones release has an RPM asset for the target
   Fedora version on the
   [releases page](https://github.com/phosphorworks/PlasmaZones/releases)
   (look for `plasmazones-<version>-<pkgrel>.fc<NN>.x86_64.rpm` — the download URL in
   `build.sh` derives `fc<NN>` from the base image automatically). Don't
   assume an older pin gains the new suffix: on the 44 → 45 bump, `.fc45`
   assets only existed from v3.5.4 on, so the pin had to move with the base.
2. Confirm which Fedora version a candidate base image tag actually is before
   pointing the `Containerfile` at it — the tag name is the source of truth
   (Universal Blue's `stable-NN` suffix *is* the Fedora major version), but you
   can double check directly against the image:

   ```bash
   podman run --rm ghcr.io/ublue-os/bazzite-dx:<tag> sh -c 'grep VERSION_ID= /etc/os-release; uname -m'
   ```

   If you're already booted into this image (rebased and rebooted), you can
   run the same check directly on the machine instead of pulling anything:

   ```bash
   grep VERSION_ID= /etc/os-release; uname -m
   ```
3. Test-build against the candidate **before** touching the file, via the
   `BAZZITE_VERSION` build-arg override:

   ```bash
   BAZZITE_VERSION=46 just build
   ```

   (see [local-testing.md](./local-testing.md)) to confirm `plasmazones` still
   installs and `pwsh` still runs. This is a local override only — CI never
   sets `BAZZITE_VERSION` (see
   [ADR-202608222345](decisions/202608222345-bazzite-version-buildarg-no-repo-variable.md));
   the daily scheduled build always uses whatever's in the file.
4. Once the test build passes, bump the `ARG BAZZITE_VERSION` default in
   `Containerfile` itself and open a PR. Only merge the bump once all checks
   pass — don't let the base image and the COPR drift to different Fedora
   versions.

### PowerShell 7 (see [powershell.md](./powershell.md))

- **New releases to pin.** `PWSH_VERSION` is pinned and does not auto-update.
  Check [PowerShell/PowerShell releases](https://github.com/PowerShell/PowerShell/releases)
  periodically for security fixes and bump the `PWSH_VERSION` repo variable.
- **`/opt` immutability stays untouched.** PowerShell is deliberately installed
  into `/usr` (not `/opt`) because `bazzite-dx` ships apps that write to `/opt`
  at runtime. If a future customization ever uncomments the
  `RUN rm /opt && mkdir /opt` line in the `Containerfile`, double check it
  doesn't conflict with those apps — and that it doesn't accidentally change
  where `pwsh` should live.
- **Architecture stays x86_64.** The download URL in `build_files/build.sh` is
  hardcoded to `linux-x64`. If this image is ever built for ARM64, that string
  must be made conditional on target arch or PowerShell installation will
  silently fetch the wrong binary.

### Discord (see [discord.md](./discord.md))

- **Rebuild cadence is load-bearing.** Discord is installed from the official
  unpinned "latest" RPM and hard-gates outdated clients with a mandatory
  "update required" screen. If scheduled image rebuilds stall (broken CI,
  disabled workflow), Discord is the first user-visible breakage — "Discord
  won't start" usually means "the image hasn't rebuilt lately."
- **Download URL shape.** The build assumes
  `discord.com/api/download?platform=linux&format=rpm` keeps redirecting to an
  installable RPM. If Discord changes or drops the RPM flavor, the build
  breaks outright.
- **x86_64 only.** Discord publishes no Linux ARM64 build; an ARM64 image
  build would need this install made conditional on target arch.

### VLC (see [vlc.md](./vlc.md))

- **The base image keeps shipping negativo17's `fedora-multimedia` repo file.**
  VLC installs via `--enable-repo="*fedora-multimedia*"`, matching the
  disabled `negativo17-fedora-multimedia.repo` baked into bazzite. If bazzite
  renames that file or switches multimedia stacks, the build breaks outright.
- **RPM Fusion stays out.** Bazzite has no RPM Fusion; its multimedia stack is
  negativo17's, and the two are documented as incompatible. Don't add RPM
  Fusion for codec-adjacent packages in future customizations.

### Base-image provenance (see [provenance.md](./provenance.md))

- **The base labels can go missing without failing the build — this already
  happened once.** `just build` stamps `org.opencontainers.image.base.name`/
  `.base.digest` and `org.ublue-gharden91.base-image.version`; nothing in CI
  asserts they survived. The rootless `ostree-rechunk` rewrite (#45/#48)
  silently dropped every custom label the first time it ran, caught only by
  manually inspecting a locally-rechunked image — the build stayed green
  throughout. Fixed by explicitly re-supplying labels via `--label`
  (ADR-202608230454), but that fix is itself a hand-maintained round-trip a
  future edit to `ostree-rechunk` could break the same way, silently, again.
  The `chunkah`/`rechunk` recipe (#47, dormant) rewrites labels explicitly
  too and has never been checked for this at all. Spot-check with
  `skopeo inspect docker://ghcr.io/gharden91/ublue-gharden91:latest` — #33
  tracks making this an actual CI assertion instead of a spot-check.
- **`unknown` in the version label means upstream stopped setting theirs.**
  The version string is read from the base's own
  `org.opencontainers.image.version`; if Bazzite drops it, ours records
  `unknown` rather than failing. The digest is still exact, so nothing is
  really lost — but it's a signal to go read the base's labels directly.

### Local VM testing (see [local-testing.md](./local-testing.md))

- **The pinned VM runner tag never auto-updates.** `just run-vm` pins
  `docker.io/qemux/qemu` to an exact tag (ADR-0014) because 7.37–7.48
  rejected our compressed qcow2s and **silently booted Alpine instead of the
  image**. Any future runner regression can fail the same way: the VM comes up
  looking healthy, so a boot "test" passes against the wrong OS entirely —
  check the GRUB entry says `Bazzite`. When bumping the pin, boot a real image
  under the new tag before merging.
- **The pin ages against the host.** An old runner can eventually break against
  a newer host kernel/KVM/podman. If it does, boot the qcow2 with host
  `qemu-system-x86_64` (documented in `local-testing.md`) while sorting out a
  newer runner.

### Microsoft Edge (see [edge.md](./edge.md))

- **The repo-disabling `sed` must keep matching.** Edge's RPM ships and
  re-enables its own `.repo` file; `build.sh` rewrites `enabled=1` to
  `enabled=0` afterwards. If Microsoft changes that file's shape, the `sed`
  silently no-ops and the image ships with a third-party repo **enabled** — the
  build still succeeds. Verify with
  `podman run --rm <image> grep enabled= /etc/yum.repos.d/microsoft-edge.repo`.
- **`repo_add_once` must stay `"false"`.** Edge ships
  `/etc/cron.daily/microsoft-edge`, which recreates the repo config *on running
  machines*. It is inert today only because no cron implementation exists in the
  base — **if `cronie` ever appears in `bazzite-dx`, that changes silently**.
  `build.sh` writes `repo_add_once="false"` to `/etc/default/microsoft-edge` to
  disarm it; check that file still exists and that Edge hasn't changed the
  mechanism after a version bump.
- **Edge depends on `/opt` being a real directory.** `Containerfile` carries
  `RUN rm /opt && mkdir /opt` (ADR-0007). Reverting `/opt` to the base symlink
  breaks the Edge install outright.
- **Unpinned by design.** Rebuilds install whatever `microsoft-edge-stable` is
  current, so a stalled rebuild cadence means an ageing browser.
- **x86_64 only.** The repo publishes no ARM64 build.

### Fonts (see [fonts.md](./fonts.md))

- **A long-lived `$HOME` can mask the image's fonts.** Emoji tofu in Chromium
  apps was traced to a stale `~/.cache/fontconfig`, not the image (ADR-0013).
  If rendering looks wrong after a base-image font change, test a **fresh user
  account** before suspecting the image; `fc-match` output is not evidence about
  what an app sees.

### Adding a new entry

When adding a new customization that could break as the base image evolves,
give it its own `docs/<feature>.md` (intent, decisions, maintenance — follow
the existing files as a template), link it in the list at the top of this
file, and add a subsection here with bullet points for whatever could
silently rot: upstream repo/COPR health, paths that assume current `/opt` or
`/usr` immutability behavior, hardcoded versions/architectures, and any
assumption about the base image's desktop environment or Fedora version.
