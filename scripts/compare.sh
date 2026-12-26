#!/usr/bin/env bash
# Runs the same commands with biopsy and with apkanalyzer and compares output and exit status.
#
# JOBS is the number of commands to run at once. If CACHE names a folder, the answers of apkanalyzer
# are kept there and used again for the same version of it, the same APK and the same command.
set -euo pipefail

usage="usage: compare.sh BIOPSY APKANALYZER APK..."
here="$(cd "$(dirname "$0")" && pwd)"
export BIOPSY="${1:?${usage}}" APKANALYZER="${2:?${usage}}"
shift 2

work="$(mktemp -d)"
export WORK="${work}" CACHE="${CACHE:-}"
trap 'rm -rf "${work}"' EXIT

checksum() { shasum -a 256 "$@" | cut -d ' ' -f 1; }

# Leaves the output of apkanalyzer in the file "theirs" of a folder, and its status in "status".
ask_reference() {
  local dir="$1" apk="$2" line="$3" key="$4" status=0
  local -a words
  read -ra words <<<"${line}"
  # The answer to a command that reads other files depends on more than the key.
  if [[ -n "${CACHE}" && "${line}" != *--proguard-* ]]; then
    key="${CACHE}/$(checksum <<<"${key} ${line}")"
    if [[ -f "${key}/status" ]]; then
      cp "${key}/theirs" "${key}/status" "${dir}"
      touch "${dir}/reused"
      return
    fi
  else
    key=""
  fi
  "${APKANALYZER}" "${words[@]}" "${apk}" >"${dir}/theirs" 2>"${dir}/theirs.err" || status=$?
  echo "${status}" >"${dir}/status"
  # Any other status means that something stopped it, which is no answer.
  if [[ -n "${key}" ]] && ((status <= 1)); then
    mkdir -p "${key}"
    cp "${dir}/theirs" "${key}"
    cp "${dir}/status" "${key}"
  fi
}

compare_one() {
  local apk="$1" line="$2" dir ours=0 theirs
  dir="$(mktemp -d "${WORK}/XXXXXX")"
  local -a words
  read -ra words <<<"${line}"
  "${BIOPSY}" "${words[@]}" "${apk}" >"${dir}/ours" 2>"${dir}/ours.err" || ours=$?
  ask_reference "${dir}" "${apk}" "${line}" "$3"
  theirs="$(<"${dir}/status")"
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
export -f checksum ask_reference compare_one

version="$(checksum "$(dirname "${APKANALYZER}")/../source.properties")"
for apk in "$@"; do
  key="${version} $(checksum "${apk}")"
  while read -r line; do printf '%s\0' "${apk}" "${line}" "${key}"; done \
    < <(grep -v '^#' "${here}/commands.txt")
done | xargs -0 -n 3 -P "${JOBS:-4}" bash -c 'compare_one "$@"' _
cat "${work}"/*/result >"${work}/log"

grep -v '^same' "${work}/log" || true
same="$(grep -c '^same' "${work}/log" || true)"
different="$(grep -c '^DIFFERENT' "${work}/log" || true)"
echo "${same} same, ${different} different"
reused="$(find "${work}" -name reused | wc -l)"
if ((reused > 0)); then echo "${reused// /} answers of apkanalyzer came from ${CACHE}"; fi
[[ "${different}" == 0 && "${same}" != 0 ]]
