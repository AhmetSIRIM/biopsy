#!/usr/bin/env bash
# Compares biopsy with apkanalyzer on a GitHub runner, which brings Java and the Android SDK.
set -euo pipefail

version="24.0"
apks="${RUNNER_TEMP}/apks"

yes | "${ANDROID_HOME}/cmdline-tools/latest/bin/sdkmanager" "cmdline-tools;${version}" >/dev/null || true
blood build biopsy.main -o ./biopsy
scripts/fetch-apks.sh "${apks}" 4
scripts/compare.sh ./biopsy "${ANDROID_HOME}/cmdline-tools/${version}/bin/apkanalyzer" "${apks}"/*.apk
