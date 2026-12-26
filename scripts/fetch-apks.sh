#!/usr/bin/env bash
# Downloads the APKs of apks.txt into a folder and checks them. Give a number to take only the
# first ones, which are the smallest.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
folder="${1:?usage: fetch-apks.sh FOLDER [COUNT]}"
count="${2:-1000}"

mkdir -p "${folder}"
grep -v '^#' "${here}/apks.txt" | head -n "${count}" | while read -r sum name url; do
  file="${folder}/${name}.apk"
  if [[ ! -f "${file}" ]]; then
    curl -fsSL --retry 3 -o "${file}.part" "${url}"
    mv "${file}.part" "${file}"
  fi
  echo "${sum}  ${file}" | shasum -a 256 -c -
done
