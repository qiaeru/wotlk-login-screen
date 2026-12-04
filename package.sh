#!/usr/bin/env bash
# Builds dist/wotlk-login-screen-<version>.zip from the Git tag v<version>.
# The files sit under Data/, so the archive unzips straight into the client folder.
set -euo pipefail

if [[ $# -ne 1 ]]; then
	echo "Usage: $0 <version>   (for example: $0 1.0.0)" >&2
	exit 1
fi

version=$1
cd "$(dirname "$0")"
mkdir -p dist
git archive --format=zip --prefix=Data/ -o "dist/wotlk-login-screen-$version.zip" "v$version" Interface
echo "dist/wotlk-login-screen-$version.zip"
