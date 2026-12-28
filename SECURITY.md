# Security

Please report a vulnerability in biopsy
[privately on GitHub](https://github.com/AhmetSIRIM/biopsy/security/advisories/new), and not in a public issue.
Only the latest version gets fixes. The advisory is published together with the version that has the fix.

An APK can come from a stranger, so these are vulnerabilities, too:

- An APK makes biopsy crash, never end, or take far more memory than its content explains.
- An APK makes biopsy start a program, or read or write files other than the ones named on the command line.

These are not:

- Control characters from an APK in the output. biopsy prints the same bytes as apkanalyzer, so that scripts can switch.
  Be careful when you print the content of an APK that you do not trust to a terminal.
- Other wrong output. That is a bug, so please open an issue for it.

biopsy is written in [Blood](https://github.com/anomalyco/blood). Report a vulnerability in Blood itself to its authors, in
private if you can. If an APK can trigger it through biopsy, or if you are not sure, report it here, too.
