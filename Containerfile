# Bazzite's Fedora-version tag suffix, overridable at build time
# (--build-arg BAZZITE_VERSION=46) to test-build against a candidate Fedora
# bump before committing to it. Must be declared before the first FROM to be
# usable in one. The default below is the actual pin (ADR-0003): bumping it
# is a reviewed Containerfile edit per "Bumping the Fedora version" in
# docs/README.md, not something CI overrides — unlike PWSH_VERSION /
# PLASMAZONES_VERSION, there is deliberately no repo-variable override for
# this one (see ADR-202608222345).
ARG BAZZITE_VERSION=45

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Base Image
# Pinned to stable-<BAZZITE_VERSION> (rather than the floating "stable" tag)
# to keep the Fedora version in lockstep with the PlasmaZones release RPMs,
# which only ship builds for specific Fedora releases (.fc<NN>). See
# docs/README.md's Maintenance Watchlist before bumping the ARG default above
# to the next Fedora release.
FROM ghcr.io/ublue-os/bazzite-dx:stable-${BAZZITE_VERSION}
## Other possible base images include:
# FROM ghcr.io/ublue-os/bazzite:testing
# FROM ghcr.io/ublue-os/aurora:stable
# FROM ghcr.io/ublue-os/bluefin-nvidia-open:stable
# 
# ... and so on, here are more base images
# Universal Blue Images: https://github.com/orgs/ublue-os/packages
# Fedora base image: quay.io/fedora/fedora-bootc:44
# CentOS base images: quay.io/centos-bootc/centos-bootc:stream10

### [IM]MUTABLE /opt
## Some bootable images, like Fedora, have /opt symlinked to /var/opt, in order to
## make it mutable/writable for users. However, some packages write files to this directory,
## thus its contents might be wiped out when bootc deploys an image, making it troublesome for
## some packages. Eg, google-chrome, docker-desktop.
##
## Uncomment the following line if one desires to make /opt immutable and be able to be used
## by the package manager.

# Make /opt a real (immutable) directory instead of a symlink to /var/opt.
# Required for RPMs that install into /opt (e.g. microsoft-edge-stable), whose
# cpio unpack fails against the /opt -> /var/opt symlink. See docs/edge.md.
RUN rm /opt && mkdir /opt

### MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.

# PowerShell version, overridable at build time (--build-arg PWSH_VERSION=...)
ARG PWSH_VERSION=7.5.2
# PlasmaZones release tag minus the "v" (e.g. 3.5.5 or 3.5.5-r3 for a package
# revision), overridable at build time (--build-arg PLASMAZONES_VERSION=...)
ARG PLASMAZONES_VERSION=3.5.5-r3
# PlasmaZones on/off switch (1 = install, 0 = skip). Off since 2026-12-07,
# when its upstream GitHub org vanished and the release download started
# 404ing (#89, ADR-202612090100). Like BAZZITE_VERSION, this is a reviewed
# Containerfile edit with no repo-variable override, so CI can't flip it
# behind a reviewer's back. Flip it to 1 to bring PlasmaZones back; the
# version pin above is the last release known to install.
ARG PLASMAZONES_ENABLED=0

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    PWSH_VERSION="${PWSH_VERSION}" PLASMAZONES_VERSION="${PLASMAZONES_VERSION}" \
    PLASMAZONES_ENABLED="${PLASMAZONES_ENABLED}" /ctx/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
