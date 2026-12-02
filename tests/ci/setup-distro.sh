#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 The OCX Authors

# Kind: CI (POSIX sh: runs on dash and busybox ash)

# Install the base toolchain a clean distro container needs before the OCX
# project toolchain takes over: VCS (git, for checkout submodules + `git
# ls-files`), the download/extract chain (curl, ca-certificates, tar, xz), and
# the Bats fixture harness deps (python3 for the HTTPS server, coreutils for
# sha256sum, findutils, grep, bash). The target SHELLS themselves (nu/fish/
# elvish) are NOT installed here -- they come from ocx.toml via `ocx exec`.
# (pwsh is not among them: ocx.sh/powershell/powershell ships glibc-only
# leaves, so it cannot come from ocx on Alpine/musl.) The sh suite also runs
# the installer under dash, busybox ash, ksh and zsh, the Windows suite reads
# .zip fixtures with bsdtar, and the elvish suite needs openssl; under
# OCX_TEST_REQUIRE_SHELLS a missing one fails the leg.
#
# Usage: setup-distro.sh [alpine|fedora|ubuntu|debian]
# Distro auto-detected from /etc/os-release when omitted.

set -eu

DISTRO="${1:-}"
if [ -z "$DISTRO" ] && [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091 # /etc/os-release exists only on the target distro
    DISTRO=$(. /etc/os-release 2>/dev/null && printf '%s' "${ID:-}")
fi

case "$DISTRO" in
    alpine)
        apk add --no-cache \
            git curl ca-certificates tar xz gzip \
            coreutils findutils grep bash python3 \
            dash busybox loksh zsh openssl libarchive-tools
        ;;
    fedora)
        dnf install -y --setopt=install_weak_deps=False \
            git curl ca-certificates tar xz gzip \
            coreutils findutils grep bash python3 \
            dash busybox ksh zsh openssl bsdtar
        dnf clean all || true
        ;;
    ubuntu | debian)
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends \
            git curl ca-certificates tar xz-utils gzip \
            coreutils findutils grep bash python3 \
            dash busybox ksh zsh openssl libarchive-tools
        rm -rf /var/lib/apt/lists/*
        ;;
    *)
        echo "setup-distro.sh: unknown distro '$DISTRO' (want: alpine, fedora, ubuntu, debian)" >&2
        exit 2
        ;;
esac

# A wrong package name must fail the job here, not as skipped Windows tests later.
command -v bsdtar >/dev/null 2>&1 || {
    echo "setup-distro.sh: bsdtar is not installed after the package install" >&2
    exit 1
}

echo "setup-distro: base deps installed for ${DISTRO}" >&2
