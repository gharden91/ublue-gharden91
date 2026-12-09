#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1

# this installs a package from fedora repos
dnf5 install -y tmux

### Install VLC from the negativo17 fedora-multimedia repo
# bazzite does NOT ship RPM Fusion (so vlc-plugins-freeworld doesn't exist
# here); its multimedia stack (full ffmpeg etc.) comes from negativo17's
# fedora-multimedia repo, whose .repo file is baked into the image but left
# disabled. Enable it for this one transaction only — same pattern bazzite's
# own Containerfile uses. negativo17's vlc is built full-featured against
# that same stack, so no -freeworld codec split is needed. See docs/vlc.md.
dnf5 install -y --enable-repo="*fedora-multimedia*" vlc

### Install Discord from the official "latest" RPM
# Deliberately NOT pinned, unlike PowerShell/PlasmaZones: Discord hard-gates
# outdated clients with a mandatory "update required" screen, so a pinned
# version would stop launching between bumps. Fetching latest on every image
# rebuild keeps the client current as long as the image rebuilds regularly.
# See docs/discord.md.
curl -fL -o /tmp/discord.rpm \
    "https://discord.com/api/download?platform=linux&format=rpm"
dnf5 install -y /tmp/discord.rpm
rm -f /tmp/discord.rpm
echo "Installed Discord version: $(rpm -q discord)"

### Install PlasmaZones (KWin snapping zones) from a pinned GitHub release
# Installed from the release RPM rather than the maintainer's COPR so the
# version is pinned and only bumps deliberately (same pattern as PowerShell
# below). The KWin effect plugin is compiled against a specific KWin version
# and stays inert under any other, so pinning also controls *when* we take a
# build that may not match the base image's KWin. See docs/plasmazones.md.
# Version can be overridden at build time via the PLASMAZONES_VERSION build
# arg (see Containerfile + .github/workflows/build.yml). Defaults if unset.
#
# PLASMAZONES_VERSION is the release *tag* minus the leading "v". Upstream
# rebuilds an unchanged source against a newer KWin as a package revision,
# tagged v<ver>-r<N> with RPMs named <ver>-<N>; the first build is the bare
# v<ver> tag with RPM release 1. So "3.5.5" -> v3.5.5 / 3.5.5-1, and
# "3.5.5-r3" -> v3.5.5-r3 / 3.5.5-3. One knob, spelled exactly like the tag,
# so the drift check compares it to upstream's latest tag with no translation.
#
# Switched off by default while upstream is unreachable: on 2026-12-07 the
# phosphor-works GitHub org started returning 404 and every build failed at
# the download below (#89). The block stays live, not commented out, so it
# keeps getting syntax-checked. To bring PlasmaZones back, set
# `ARG PLASMAZONES_ENABLED=1` in the Containerfile and, if it moved, point
# PLASMAZONES_REPO at the new owner/repo. See docs/plasmazones.md and
# ADR-202612090100.
if [[ "${PLASMAZONES_ENABLED:-0}" == "1" ]]; then
    PLASMAZONES_REPO="phosphor-works/PlasmaZones"
    PLASMAZONES_VERSION="${PLASMAZONES_VERSION:-3.5.5-r3}"
    if [[ "${PLASMAZONES_VERSION}" =~ ^(.+)-r([0-9]+)$ ]]; then
        PLASMAZONES_UPSTREAM="${BASH_REMATCH[1]}"
        PLASMAZONES_PKGREL="${BASH_REMATCH[2]}"
    else
        PLASMAZONES_UPSTREAM="${PLASMAZONES_VERSION}"
        PLASMAZONES_PKGREL=1
    fi
    FEDORA_RELEASE="$(rpm -E %fedora)"
    curl -fL -o /tmp/plasmazones.rpm \
        "https://github.com/${PLASMAZONES_REPO}/releases/download/v${PLASMAZONES_VERSION}/plasmazones-${PLASMAZONES_UPSTREAM}-${PLASMAZONES_PKGREL}.fc${FEDORA_RELEASE}.x86_64.rpm"
    dnf5 -y install /tmp/plasmazones.rpm
    rm -f /tmp/plasmazones.rpm

    # Surface (but don't fail on) KWin version skew: the PlasmaZones effect only
    # loads under the exact KWin it was built against, so flag a mismatch in the
    # build log instead of finding out from a desktop notification later. The
    # built-against version is embedded as a string in the effect plugin (and, in
    # practice, appears exactly once), so we read it back and compare.
    PLASMAZONES_PLUGIN="$(rpm -ql plasmazones | grep -E '/kwin/.*\.so$' | head -n1)" || PLASMAZONES_PLUGIN=""
    KWIN_VERSION="$(rpm -q --whatprovides --qf '%{VERSION}\n' kwin | head -n1)" || KWIN_VERSION=""
    if [[ -n "${PLASMAZONES_PLUGIN}" && "${KWIN_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]]; then
        # Build a "6[.]7[.][0-9]+" regex from the running KWin's X.Y series so the
        # diagnostic ignores unrelated Qt/KF version strings in the binary, and log
        # every same-series version the plugin embeds (not just a yes/no match).
        KWIN_MM="${KWIN_VERSION%.*}"           # 6.7.1 -> 6.7
        KWIN_RE="${KWIN_MM%.*}[.]${KWIN_MM#*.}[.][0-9]+"   # -> 6[.]7[.][0-9]+
        PLUGIN_KWIN_VERS="$(grep -aEo "${KWIN_RE}" "${PLASMAZONES_PLUGIN}" | sort -u | paste -sd' ' -)" || PLUGIN_KWIN_VERS=""
        echo "PlasmaZones skew check: image KWin=${KWIN_VERSION}; plugin embeds KWin ${KWIN_MM}.x=[${PLUGIN_KWIN_VERS:-none}]"
        if printf '%s\n' ${PLUGIN_KWIN_VERS} | grep -qxF "${KWIN_VERSION}"; then
            echo "PlasmaZones effect plugin matches image KWin ${KWIN_VERSION} — zones will load."
        else
            echo "WARNING: PlasmaZones ${PLASMAZONES_VERSION} is not built against this image's KWin ${KWIN_VERSION} (embeds [${PLUGIN_KWIN_VERS:-none}])." >&2
            echo "WARNING: The effect will stay inert (zones won't work) until the versions align — pin a matching release or see docs/plasmazones.md." >&2
        fi
    else
        echo "WARNING: could not determine PlasmaZones/KWin versions for the skew check (plugin='${PLASMAZONES_PLUGIN}', kwin='${KWIN_VERSION}')" >&2
    fi
else
    echo "PlasmaZones: disabled (PLASMAZONES_ENABLED=${PLASMAZONES_ENABLED:-0}), skipping install. See docs/plasmazones.md."
fi

### Install PowerShell 7 from Microsoft's tarball into /usr
# bazzite-dx bundles apps (docker-desktop, code, etc.) that write to /opt at
# runtime, so we can't make /opt immutable. Instead install into /usr, which is
# immutable and re-provisioned on every bootc deploy, keeping pwsh updatable.
# Version can be overridden at build time via the PWSH_VERSION build arg
# (see Containerfile + .github/workflows/build.yml). Defaults if unset.
PWSH_VERSION="${PWSH_VERSION:-7.5.2}"
curl -fL -o /tmp/powershell.tar.gz \
    "https://github.com/PowerShell/PowerShell/releases/download/v${PWSH_VERSION}/powershell-${PWSH_VERSION}-linux-x64.tar.gz"
mkdir -p /usr/lib/microsoft/powershell/7
tar -xzf /tmp/powershell.tar.gz -C /usr/lib/microsoft/powershell/7
chmod +x /usr/lib/microsoft/powershell/7/pwsh
ln -sf /usr/lib/microsoft/powershell/7/pwsh /usr/bin/pwsh
rm -f /tmp/powershell.tar.gz

### Install Microsoft Edge (stable) from Microsoft's RPM repo
# Edge is installed as a native RPM rather than a Flatpak so features like
# native messaging (password managers, SSO/PIV) and system integration work.
rpm --import https://packages.microsoft.com/keys/microsoft.asc
cat >/etc/yum.repos.d/microsoft-edge.repo <<'EOF'
[microsoft-edge]
name=microsoft-edge
baseurl=https://packages.microsoft.com/yumrepos/edge
enabled=1
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF
dnf5 install -y microsoft-edge-stable
# The Edge package ships (and re-enables) its own microsoft-edge.repo for its
# self-update mechanism. Force it disabled so the final image doesn't pull
# third-party updates; updates come from rebuilding the image instead.
sed -i 's/^enabled=1/enabled=0/' /etc/yum.repos.d/microsoft-edge.repo
# The sed above only fixes the image. Edge also ships
# /etc/cron.daily/microsoft-edge, which *recreates* the repo config on a running
# machine when repo_add_once="true". It never fires today only because no cron
# implementation is installed in the base — disarm it so the repo stays disabled
# even if cronie ever appears. See docs/edge.md.
echo 'repo_add_once="false"' >/etc/default/microsoft-edge

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
# dnf5 -y copr disable ublue-os/staging

#### Example for enabling a System Unit File

systemctl enable podman.socket
