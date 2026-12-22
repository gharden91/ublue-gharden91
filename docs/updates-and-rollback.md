# Updating, pinning and rolling back

How to manage this image on a machine that runs it. `rpm-ostree` keeps whole
versions of the OS, called *deployments*, side by side. An update adds a new one
and you switch to it by rebooting, so the version you're using is never changed
underneath you.

## See what you have

```bash
rpm-ostree status
```

The first entry is what boots next. `●` marks the one running now, and
`Pinned: yes` marks the ones that are kept.

To see which Bazzite a deployment was built on, see
[provenance.md](./provenance.md).

## Update

```bash
rpm-ostree upgrade
systemctl reboot
```

`ujust update` does this too, and also updates Flatpaks and other tools.

## Pin a version you trust

Normally only the running, previous and pending versions are kept, so a second
update removes your last known-good one. Pin it to keep it:

```bash
sudo ostree admin pin booted
```

`rollback` and `pending` work in place of `booted`, and so does a number: the
position in `rpm-ostree status`, counting from 0 at the top. Positions shift
after every update, so check first.

```bash
sudo ostree admin pin --unpin 2   # let entry 2 be cleaned up again
```

Pin before anything risky: a Fedora version bump, a base image change, or a
change to how the image is built. Pins cost disk space, so remove old ones.

## Go back

- **It won't boot, or the desktop is broken:** restart, open the boot menu and
  pick an older entry. That lasts for one boot.
- **Make the previous version the default again:**

  ```bash
  rpm-ostree rollback
  systemctl reboot
  ```

Each deployment has its own `/etc`, so settings changed there since the update
don't come back with you. `/var` is shared by all of them, and that includes
your home directory: rolling back doesn't undo changes to your files.

An automatic or manual update will bring the bad version back while `latest`
still points to it. To avoid that, stay on one build as below.

## Stay on one build

Pinning keeps a version around but doesn't stop updates. To stop on a specific
build, rebase to a dated tag. List them:

```bash
skopeo list-tags docker://ghcr.io/gharden91/ublue-gharden91
```

Tags like `latest-20261221-a59cf77` name one day and commit. Take the image
address shown in `rpm-ostree status` and change only the tag, keeping the prefix
(`ostree-image-signed:docker://` or `ostree-unverified-registry:`):

```bash
rpm-ostree rebase <prefix>ghcr.io/gharden91/ublue-gharden91:latest-20261221-a59cf77
systemctl reboot
```

You get no updates there, security fixes included. Rebase to `:latest` the same
way to start again.

## Installing packages

```bash
rpm-ostree install <package>     # add to this machine only, after a reboot
rpm-ostree uninstall <package>
rpm-ostree reset                 # remove every local package and override
```

Keep this for short experiments. Anything worth keeping goes in
`build_files/build.sh`, so every machine gets it
([ADR-0001](./decisions/0001-bake-into-image-not-runtime-layering.md)).

## Free up space

```bash
rpm-ostree cleanup -p   # drop an update that hasn't been booted yet
rpm-ostree cleanup -r   # drop the previous version (you can't roll back to it)
```
