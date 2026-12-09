# Local build & testing

How to build this image on your own machine and verify changes before pushing.

## Prerequisites

- `podman` and `just` installed (both ship on the ublue base images).
- Disk space and time for the first build: it pulls the multi-GB
  `bazzite-dx:stable` base image. Subsequent builds reuse the cache.

## Build the image

```bash
just build
```

This wraps `podman build` and tags the result `localhost/ublue-gharden91:latest`
(name/tag come from `image-template.env`).

Build with a specific PowerShell or PlasmaZones version (see
`docs/powershell.md` / `docs/plasmazones.md`):

```bash
PWSH_VERSION=7.5.2 just build
PLASMAZONES_ENABLED=1 PLASMAZONES_VERSION=3.5.5-r3 just build  # PlasmaZones is off unless enabled
```

Changing either version re-downloads that release; otherwise rebuilds are fast.

Raw equivalent if you don't have `just`:

```bash
podman build --pull=newer -t ublue-gharden91:latest -f Containerfile .
```

## Check Justfile syntax

```bash
just check
```

## Test the image

Confirm a package installed (e.g. Discord — see `docs/discord.md`):

```bash
podman run --rm ublue-gharden91:latest rpm -q discord
```

List the files a package installed:

```bash
podman run --rm ublue-gharden91:latest rpm -ql discord
```

Print the PowerShell version table (the main smoke test for our changes):

```bash
podman run --rm -e HOME=/tmp ublue-gharden91:latest pwsh -c '$PSVersionTable'
```

Just the version string:

```bash
podman run --rm -e HOME=/tmp ublue-gharden91:latest pwsh -c '$PSVersionTable.PSVersion.ToString()'
```

Interactive PowerShell session:

```bash
podman run --rm -it -e HOME=/tmp ublue-gharden91:latest pwsh
```

Poke around the whole filesystem in a shell:

```bash
podman run --rm -it ublue-gharden91:latest bash
```

> **Note:** desktop components like KWin extensions can't be exercised in a
> headless container — the container test only confirms the package and its
> files are present. To see PlasmaZones actually working you need to boot the
> image (see below) into a Plasma session.

## Poke around inside the built image

```bash
podman run --rm -it -e HOME=/tmp ublue-gharden91:latest bash
```

> **Note on `-e HOME=/tmp`:** running `pwsh` as root in a bare container fails
> with `Could not find a part of the path '/root/.cache'` because that dir
> doesn't exist. Pointing `HOME` at a writable path avoids it. This is a
> container-run artifact only — on a real booted system the path exists and
> `pwsh` starts normally.

## Rechunk the image (optional)

```bash
just ostree-rechunk
```

Splits the built image into content-addressed layers for smaller delta
updates on real machines — the same step CI runs on every build/PR. It's
rootless now (no `sudo` needed to run it yourself, unlike CI's old wrapper —
see `docs/provenance.md`).

**Skip this for almost all local testing.** Rechunking only repackages the
image's *layers*; it doesn't touch file content, so a plain `just build`
followed by the container tests above or a VM boot (below) exercises the
exact same rootfs a rechunked image would. Building `-qcow2`/`-raw`/`-iso`
doesn't require a rechunked image either — `bootc-image-builder` works from
whatever's tagged `localhost/ublue-gharden91:latest` regardless. It also
isn't free: on CI hardware the rootless rechunk step alone runs ~16 minutes
(down from ~30 rootful, see PR #48) on top of the build; expect a similar
order of magnitude locally.

**Do run it locally** when you're specifically changing the `ostree-rechunk`
(or `rechunk`, the chunkah-based alternative — dormant, not wired into CI)
recipe itself, or the CI wiring around it in `build.yml`. Two things worth
checking after a local rechunk in that case:

```bash
just build
just ostree-rechunk
```

- It completes without needing `sudo` — if it asks for root, something
  regressed the rootless path (`docs/decisions/` has the rationale if this
  needs revisiting).
- The base-provenance labels survived. `compose build-chunked-oci`'s
  rootless `--rootfs` mode has no OCI image config to read at all — a
  mounted rootfs is just files, so it can't carry a source image's labels
  through the way the old `--from`-based recipe did (see PR #48's fix
  commit for the full story: rpm-ostree's label-propagation fix is
  `--from`-only, and the rootless rewrite needed an explicit `--label`
  round-trip added back in to still preserve them). Check on the local
  image, no boot required:

  ```bash
  podman image inspect ublue-gharden91:latest --format '{{ json .Config.Labels }}' \
    | jq 'with_entries(select(.key|test("base|image.version")))'
  ```

  Expect all three: `org.opencontainers.image.base.name`,
  `org.opencontainers.image.base.digest`, and
  `org.ublue-gharden91.base-image.version`. Drop the `select` to see the
  full label set (`docs/provenance.md` has more on what each one means and
  how to check a *booted* system instead of a local image via
  `rpm-ostree status --json`).

## Build a bootable disk image (optional)

The container test above is enough to verify software installs. To actually
boot the image in a VM, build a disk image instead:

```bash
just build-qcow2   # VM disk image
just build-iso     # installer ISO
just build-raw     # raw disk image
```

> **For local iteration, prefer `build-raw` over `build-qcow2`.** Both run the
> same `bootc-image-builder` pipeline; `build-qcow2` adds a `qemu-img convert
> -c` compression pass afterward, which is usually the single biggest chunk of
> wall-clock time for a disk this size (`minsize = 20 GiB` in
> `disk_config/disk.toml`) — skipping it is what actually makes local testing
> fast. Trade-off: `output/raw/disk.raw` is the disk's full uncompressed size
> on disk instead of qcow2's compressed size, so it eats more local space
> while you iterate (see "Clean up local build artifacts" below). Reach for
> `build-qcow2` only when you specifically need the compact file.

## Boot the image in a VM

Boot the built qcow2 in an ephemeral QEMU VM:

```bash
just run-vm-qcow2   # alias: just run-vm
```

Notes:

- It builds the qcow2 first if `output/qcow2/disk.qcow2` doesn't exist, so this
  one command covers both build and boot.
- The VM is served over a **web VNC console in your browser**, not a native
  window. It prints `Connect to http://localhost:<port>` (port starts at 8006)
  and auto-opens that URL after ~30s. If the browser doesn't open, visit the URL
  manually.
- Specs are hardcoded in the recipe: 4 cores, 8G RAM, 64G disk, TPM + GPU
  enabled, using `/dev/kvm` (virtualization must be enabled on the host).
- The VM is ephemeral (`--rm`) — Ctrl-C in the terminal discards it.
- It boots `localhost/ublue-gharden91:latest`, i.e. whichever branch you built
  last. To test features from multiple branches together, merge them first, then
  rebuild.

### Boot the raw image instead — the fast path

```bash
just run-vm-raw
```

Same `_run-vm` recipe as `run-vm-qcow2` and every note above applies
unchanged (web VNC, hardcoded specs, ephemeral, boots whatever you built
last) — it's just pointed at `output/raw/disk.raw` instead of
`output/qcow2/disk.qcow2`, and builds that with `build-raw` first if it's
missing. There's no `run-vm`-style short alias for it, so type the full name.
This is the pairing to reach for while iterating: `just run-vm-raw` alone
builds (skipping the qcow2 compression pass) and boots in one command.

The Alpine-boot bug below is specific to `bootc-image-builder`'s *compressed*
qcow2s, so it doesn't apply to raw images — moot in practice either way,
since `_run-vm` pins the same known-good runner tag for every image type.

### If the VM boots Alpine instead of the image

**Fixed upstream in 7.49; `_run-vm` pins a fixed tag — see below if it
recurs.** `qemux/qemu` **7.37** (2026-07-19) added a GPT probe to its boot
detection, and through **7.48** it rejects `bootc-image-builder`'s compressed
qcow2s with:

```
ERROR: Failed to read the complete GPT partition entry array!
❯ Retrieving latest Alpine Linux version...
```

It then silently downloads and boots Alpine, so you land at an Alpine login
prompt instead of the image. **The disk is fine** — `qemu-img check` passes; the
probe is what's wrong. Rebuilding the image does not help.

The cause is a `qemu-img dd` quirk: its `count=` is an *end position* counted
from the start of the disk, not a block count after `skip=`. The probe read the
GPT entry array (which starts at LBA 2) with `skip=2 count=<array size>`, so it
always came back two sectors short and failed its own size check — even though
the EFI partition it was looking for was in the bytes it did read. Upstream
[`53cda3b`](https://github.com/qemus/qemu/commit/53cda3b) (first released in
7.49) passes `count=$((skip + count))`.

`_run-vm` pins a tag that has that fix, and uses `--pull=missing` so `latest`
is never silently pulled in — a runner that boots the wrong OS while looking
healthy is exactly what a pin protects against (ADR-0014). Tags 7.33–7.36 also
work (they predate the probe); 7.37–7.48 do not.

To try a different release without editing the Justfile:

```bash
VM_RUNNER_IMAGE=docker.io/qemux/qemu:TAG just run-vm
```

To check whether a given tag carries the fix (the error string itself is still
present in fixed releases, so grep for the corrected read instead):

```bash
podman run --rm --entrypoint bash docker.io/qemux/qemu:TAG \
  -c 'grep -c "count=\"\$((skip + count))\"" /run/install.sh'
```

`1` means fixed. Either way, the real test is a boot: GRUB must show
`Bazzite (ostree:0)`, not Alpine.

Fallback that bypasses the runner container entirely — boot the disk with host
QEMU from the repo root:

```bash
qemu-system-x86_64 -enable-kvm -m 8G -smp 4 -cpu host \
  -drive file=output/qcow2/disk.qcow2,format=qcow2 \
  -bios /usr/share/OVMF/OVMF_CODE.fd
```

(UEFI firmware is required; no web VNC — QEMU opens a native window.)

What to check once it boots:

1. It reaches a Plasma login/desktop (confirms the image boots).
2. If PlasmaZones is switched on (`PLASMAZONES_ENABLED=1`), it loads — *System Settings > Window Management > KWin Scripts /
   Effects*, or drag a window to a screen edge to see zones. This can only be
   verified in a real session, not a container.
3. Any CLI tools run as a normal user (e.g. open a terminal and run the tool
   directly).

## Verifying the whole thing built

A successful `just build` ends with `bootc container lint` passing and prints
`Successfully tagged localhost/ublue-gharden91:latest`.

## Clean up local build artifacts

Disk-image builds are big — each qcow2 is ~7–8 GB, and a raw image runs
larger still (`output/raw/disk.raw` is uncompressed, closer to the
`minsize = 20 GiB` filesystem itself) — and they accumulate fast. Two things
pile up in the repo root:

- `output/` — the finished disk images (`output/qcow2/disk.qcow2`,
  `output/raw/disk.raw`).
- `_build-bib.*` — temp dirs `bootc-image-builder` creates. Normally moved into
  `output/` and removed at the end of a build, but an **interrupted or failed
  build leaves them behind**, each holding a full-size disk image.

Both are gitignored, so `git status` will not warn you about tens of GB sitting
there. Check with `du -sh output _build-bib.*` and clean up with:

```bash
just sudo-clean
```

Use `sudo-clean`, not plain `just clean`: the temp dirs are created by a rootful
`podman run`, so their contents are root-owned and an unprivileged `rm` fails on
them. (`just clean` is fine when only `output/` exists.) Both also remove
`previous.manifest.json`, `changelog.md`, and `output.env`.

> **Why a stale `output/` matters:** `just build-qcow2` finishes by moving its
> temp dir into `output/`, which fails with `mv: cannot overwrite 'output/qcow2':
> Directory not empty` if a previous build's output is still there. The build
> itself succeeds and then the recipe exits 1 at the very last step — so a
> "failed" qcow2 build is often just this. Run `just sudo-clean` and rebuild.

Podman image layers are separate and not touched by `just clean`. To reclaim
that space:

```bash
podman image prune          # dangling layers only
podman rmi localhost/ublue-gharden91:latest
```

Removing the base image forces a multi-GB re-pull on the next build, so keep it
unless you actually need the space.
