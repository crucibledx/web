#!/bin/sh
# Installs ember on macOS or Linux from its GitHub releases:
#
#   curl -fsSL https://crucibledx.dev/ember/install.sh | sh
#
# EMBER_VERSION pins a release, such as 0.1.0 (default: the latest published one). EMBER_INSTALL_DIR is where the
# binary goes (default: ~/.local/bin). EMBER_RELEASES_URL replaces https://github.com/crucibledx/ember/releases with a
# server of the same layout, such as a mirror or install/test.sh's fake one.
#
# Needs curl, tar, awk and sha256sum or shasum, and no root: it never runs sudo. The archive's SHA-256 must match the
# release's checksums.txt, or nothing is installed. It runs `ember setup --dry-run`, which changes nothing; harness
# settings change only when you run `ember setup` yourself.
#
# Everything is inside main, called on the last line, so a download cut short runs nothing.
set -eu

say() {
	printf '%s\n' "$*"
}

fail() {
	printf 'ember install: %s\n' "$*" >&2
	exit 1
}

need() {
	command -v "$1" >/dev/null 2>&1 || fail "needs $1; install it and run this again"
}

detect_platform() {
	case $(uname -s) in
	Darwin) os=darwin ;;
	Linux) os=linux ;;
	MINGW* | MSYS* | CYGWIN*) fail "on Windows, run install.ps1 in PowerShell: irm https://crucibledx.dev/ember/install.ps1 | iex" ;;
	*) fail "no ember release for $(uname -s); releases are for macOS, Linux and Windows" ;;
	esac
	case $(uname -m) in
	x86_64 | amd64) arch=amd64 ;;
	arm64 | aarch64) arch=arm64 ;;
	*) fail "no ember release for $(uname -m) on $os; releases are for amd64 and arm64" ;;
	esac
	# A shell under Rosetta reports x86_64 on Apple silicon; the native binary is the one to install.
	if [ "$os" = darwin ] && [ "$arch" = amd64 ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then
		arch=arm64
	fi
}

# GitHub redirects /latest to /tag/v<version> of the latest published release, or to the releases page when there is
# none yet (prereleases do not count).
resolve_version() {
	if [ -n "${EMBER_VERSION:-}" ]; then
		version=${EMBER_VERSION#v}
	else
		latest=$(curl -fsSL --retry 3 -o /dev/null -w '%{url_effective}' "$releases/latest") ||
			fail "cannot reach $releases/latest"
		case $latest in
		*/tag/v*) version=${latest##*/tag/v} ;;
		*) fail "no published release at $releases yet; set EMBER_VERSION to a version listed there" ;;
		esac
	fi
	case $version in
	'' | *[!0-9A-Za-z.+-]*) fail "EMBER_VERSION must be a release version such as 0.1.0, got '$version'" ;;
	esac
}

sha256() {
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1" | awk '{print $1}'
	else
		shasum -a 256 "$1" | awk '{print $1}'
	fi
}

download() {
	curl -fsSL --retry 3 -o "$tmp/$1" "$releases/download/v$version/$1" ||
		fail "cannot download $1 of release $version from $releases"
}

verify() {
	expected=$(awk -v name="$archive" '$2 == name || $2 == "*" name { print $1; exit }' "$tmp/checksums.txt")
	[ -n "$expected" ] || fail "checksums.txt of release $version does not list $archive; nothing was installed"
	actual=$(sha256 "$tmp/$archive")
	[ "$actual" = "$expected" ] ||
		fail "checksum mismatch for $archive: checksums.txt has $expected, the download has $actual; nothing was installed"
}

# The new binary is copied next to the old one and renamed over it, so an interrupted install leaves the old one.
install_binary() {
	tar -xzf "$tmp/$archive" -C "$tmp" bin/ember || fail "$archive has no bin/ember; nothing was installed"
	mkdir -p "$dir" 2>/dev/null && [ -w "$dir" ] ||
		fail "cannot write to $dir; set EMBER_INSTALL_DIR to a directory you own (this script never uses sudo)"
	staged="$dir/.ember.install.$$"
	if ! { cp "$tmp/bin/ember" "$staged" && chmod 755 "$staged" && mv -f "$staged" "$dir/ember"; }; then
		fail "cannot write $dir/ember; the installed ember, if any, is unchanged"
	fi
	staged=
}

main() {
	need curl
	need tar
	need awk
	command -v sha256sum >/dev/null 2>&1 || command -v shasum >/dev/null 2>&1 || fail "needs sha256sum or shasum"
	releases=${EMBER_RELEASES_URL:-https://github.com/crucibledx/ember/releases}
	releases=${releases%/}
	dir=${EMBER_INSTALL_DIR:-${HOME:?HOME is not set}/.local/bin}

	detect_platform
	resolve_version
	archive="ember_${version}_${os}_${arch}.tar.gz"
	tmp=$(mktemp -d "${TMPDIR:-/tmp}/ember-install.XXXXXX")
	staged=
	trap 'rm -rf "$tmp"; if [ -n "$staged" ]; then rm -f "$staged"; fi' EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM

	say "Downloading ember $version for $os/$arch"
	download checksums.txt
	download "$archive"
	verify
	install_binary
	say "Installed $dir/ember"
	"$dir/ember" version || fail "installed $dir/ember, but it does not run on this machine"

	ember="$dir/ember"
	case ":$PATH:" in
	*":$dir:"*) ember=ember ;;
	*)
		say ""
		say "$dir is not on your PATH. Add this line to your shell profile (~/.zshrc, ~/.bashrc or ~/.profile):"
		say "  export PATH=\"$dir:\$PATH\""
		;;
	esac

	say ""
	say "ember setup --dry-run (shows what setup would change, and changes nothing):"
	status=0
	"$dir/ember" setup --dry-run </dev/null || status=$?
	if [ "$status" -ne 0 ]; then
		say "ember setup --dry-run exited $status; its output above says why."
	fi
	say ""
	say "Next: run '$ember setup' to point your coding agents at Ember."
}

main "$@"
