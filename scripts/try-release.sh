#!/usr/bin/env bash
# Unpacks an archive of package-release.sh and tries the program in it on a real app.
# Usage: try-release.sh ARCHIVE [TAG], where a TAG has to match the version of the program.
set -euo pipefail

archive="${1:?usage: try-release.sh ARCHIVE [TAG]}"
tag="${2:-}"
here="$(cd "$(dirname "$0")" && pwd)"

tar -xzf "${archive}"
biopsy="./$(basename "${archive}" .tar.gz)/biopsy"
"${here}/fetch-apks.sh" apks 1
apk=apks/calculator.apk

"${biopsy}" --version | grep -F "${tag#v}"
"${biopsy}" apk summary "${apk}" | grep -F org.fossify.math
"${biopsy}" apk download-size "${apk}"
"${biopsy}" dex packages "${apk}" | grep -F org.fossify.math.activities.MainActivity >/dev/null
"${biopsy}" apk diff "${apk}" "${apk}"
