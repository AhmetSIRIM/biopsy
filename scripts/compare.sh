#!/usr/bin/env bash
# Runs the same commands with biopsy and with apkanalyzer and compares output and exit status.
set -euo pipefail

usage="usage: compare.sh BIOPSY APKANALYZER APK..."
here="$(cd "$(dirname "$0")" && pwd)"
export BIOPSY="${1:?${usage}}" APKANALYZER="${2:?${usage}}"
shift 2

work="$(mktemp -d)"
export WORK="${work}"
trap 'rm -rf "${work}"' EXIT

compare_one() {
  local apk="$1" line="$2" dir ours=0 theirs=0
  dir="$(mktemp -d "${WORK}/XXXXXX")"
  local -a words
  read -ra words <<<"${line}"
  "${BIOPSY}" "${words[@]}" "${apk}" >"${dir}/ours" 2>"${dir}/ours.err" || ours=$?
  "${APKANALYZER}" "${words[@]}" "${apk}" >"${dir}/theirs" 2>"${dir}/theirs.err" || theirs=$?
  # A file of its own keeps the lines of parallel jobs apart.
  exec >"${dir}/result"
  if [[ "${ours}" == "${theirs}" ]] && cmp -s "${dir}/ours" "${dir}/theirs"; then
    echo "same ${apk##*/} ${line}"
  else
    echo "DIFFERENT ${apk##*/} ${line} (exit ${ours}, apkanalyzer ${theirs})"
    diff "${dir}/ours" "${dir}/theirs" | head -n 6 | cut -c 1-200 || true
    head -n 3 "${dir}/ours.err"
  fi
}
export -f compare_one

for apk in "$@"; do
  while read -r line; do printf '%s\0%s\0' "${apk}" "${line}"; done \
    < <(grep -v '^#' "${here}/commands.txt")
done | xargs -0 -n 2 -P "${JOBS:-4}" bash -c 'compare_one "$@"' _
cat "${work}"/*/result >"${work}/log"

grep -v '^same' "${work}/log" || true
same="$(grep -c '^same' "${work}/log" || true)"
different="$(grep -c '^DIFFERENT' "${work}/log" || true)"
echo "${same} same, ${different} different"
[[ "${different}" == 0 && "${same}" != 0 ]]
