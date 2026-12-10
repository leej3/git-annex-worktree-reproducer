#!/bin/sh
set -eu

if [ "$#" -ne 2 ] || { [ "$1" != baseline ] && [ "$1" != patched ]; }; then
    echo "Usage: sh build-git.sh baseline|patched OUTPUT_PARENT" >&2
    exit 2
fi

mode=$1
script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
mkdir -p "$2"
output=$(CDPATH='' cd -- "$2" && pwd)
build=$(mktemp -d "$output/git-$mode.XXXXXX")
archive="$build/git-v2.55.0.tar.gz"
checksum=72923418db7b26dfddc21e2268660c5118e560bdfaa09b4489b67b38e9b69c49

curl --fail --silent --show-error --location \
    https://codeload.github.com/git/git/tar.gz/refs/tags/v2.55.0 --output "$archive"
printf '%s  %s\n' "$checksum" "$archive" | shasum -a 256 -c - >&2
mkdir "$build/src"
tar -xzf "$archive" --strip-components=1 -C "$build/src"
cd "$build/src"
if [ "$mode" = patched ]; then
    git apply "$script_dir/patches/git-worktree-symlink.prototype.patch"
    git apply "$script_dir/patches/git-worktree-symlink.regression-tests.patch"
    git apply "$script_dir/patches/git-worktree-protect-ignored.prototype.patch"
    git apply "$script_dir/patches/git-worktree-protect-ignored.regression-test.patch"
fi
if ! make -j "${JOBS:-4}" all NO_RUST=YesPlease NO_GETTEXT=YesPlease > "$build/build.log" 2>&1; then
    tail -30 "$build/build.log" >&2
    exit 1
fi
printf '%s\n' "$build/src/bin-wrappers/git"
