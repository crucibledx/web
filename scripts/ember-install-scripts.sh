#!/bin/sh
# Ember's install scripts are served from public/ember/ as byte-for-byte copies of install/ in crucibledx/ember at the
# commit pinned in scripts/ember-install.ref. Copies keep a deploy independent of GitHub; this script keeps them honest.
#
#   scripts/ember-install-scripts.sh check         copies match the pinned commit (fails), and ember main (warns)
#   scripts/ember-install-scripts.sh sync [<sha>]  copy install/ at <sha> (default: ember main now) and pin it
set -eu

cd "$(dirname "$0")/.."
repo=https://github.com/crucibledx/ember
files='install.sh install.ps1'
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fetch() {
	curl -fsSL --retry 3 -o "$tmp/$2" "https://raw.githubusercontent.com/crucibledx/ember/$1/install/$2"
}

# Raw URLs also resolve commits that exist only in a fork, so a pin must be a full sha on ember's main.
require_on_main() {
	case $1 in *[!0-9a-f]*) set -- '' ;; esac
	[ ${#1} -eq 40 ] || { echo "the ember pin must be a full 40-character commit sha" >&2; exit 2; }
	git init -q "$tmp/ember"
	git -C "$tmp/ember" fetch -q --filter=blob:none "$repo" main
	git -C "$tmp/ember" merge-base --is-ancestor "$1" FETCH_HEAD ||
		{ echo "$1 is not a commit on crucibledx/ember main" >&2; exit 1; }
}

case ${1:-} in
check)
	ref=$(cat scripts/ember-install.ref)
	require_on_main "$ref"
	for f in $files; do
		fetch "$ref" "$f"
		cmp -s "$tmp/$f" "public/ember/$f" || {
			echo "public/ember/$f is not install/$f at crucibledx/ember $ref; run: $0 sync $ref" >&2
			exit 1
		}
		if ! fetch main "$f"; then
			echo "::warning::cannot fetch install/$f from crucibledx/ember main; check whether it moved"
		elif ! cmp -s "$tmp/$f" "public/ember/$f"; then
			echo "::warning::install/$f changed on crucibledx/ember main; run $0 sync to serve the new one"
		fi
	done
	;;
sync)
	if [ $# -ge 2 ]; then
		ref=$2
	else
		ref=$(git ls-remote "$repo" refs/heads/main) || { echo "cannot read crucibledx/ember main" >&2; exit 1; }
		ref=${ref%%	*}
	fi
	require_on_main "$ref"
	for f in $files; do fetch "$ref" "$f"; done
	for f in $files; do mv "$tmp/$f" "public/ember/$f"; done
	echo "$ref" >scripts/ember-install.ref
	echo "public/ember/ now serves install/ from crucibledx/ember $ref"
	;;
*)
	echo "usage: $0 check | sync [<ember commit sha>]" >&2
	exit 2
	;;
esac
