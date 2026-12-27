# biopsy

Looks inside an APK, with the same output as apkanalyzer from the Android SDK, and says what changed between two APKs.

- Before writing Blood, read `skills/blood/SKILL.md` in https://github.com/anomalyco/blood under the tag pinned in
  `package.blood`, and the topics in `blood guide list`.

  Why: Blood is pre-alpha and may change with every release.

- When biopsy and apkanalyzer differ in the output or the exit status, apkanalyzer is right until proven otherwise. A
  difference on purpose is listed in the README under "The same output".

  Why: scripts can only switch if they get the same bytes.

- An APK is untrusted input. A damaged one gets a clear error, never a crash or endless work.

  Why: people look inside APKs from strangers, and a small file can unfold without end.

- Commits are atomic and build on their own. Everything in the repository is in short, plain English.

  Why: any commit can be reviewed or reverted alone, and anyone can read it.

- After changing a command, run `scripts/compare.sh` as the README describes. A new command also gets its lines in
  `scripts/commands.txt`.

  Why: the unit tests check parts, and only the comparison sees that the whole output is the same.
