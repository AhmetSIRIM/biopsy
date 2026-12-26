# biopsy

Looks inside an APK, fast. biopsy has the commands and the output of `apkanalyzer` from the Android
SDK, but it is one small program that starts at once and needs no Java. It is written in
[Blood](https://github.com/anomalyco/blood).

```console
$ biopsy files list --raw-size --files-only calculator.apk | sort -rn | head -3
```

## Build

Install Blood, then:

```sh
blood build biopsy.main -o biopsy
```

## Commands

So far: `apk file-size`, `apk download-size`, `files list`, `files cat`, `dex list`,
`dex references` and `dex packages`. `biopsy --help` lists them with their options.

## The same output

`scripts/compare.sh` runs the commands of `scripts/commands.txt` with both programs on real apps
and fails if one byte or an exit status differs:

```sh
scripts/fetch-apks.sh apks
scripts/compare.sh ./biopsy "$ANDROID_HOME/cmdline-tools/latest/bin/apkanalyzer" apks/*.apk
```

Different on purpose:

- Error messages have their own words. Scripts should look at the exit status.
- An unknown command ends with status 1. apkanalyzer prints its help and ends with 0.
- A missing file is an error for `apk file-size`. apkanalyzer prints `-1` and ends with 0.
- An APK with encrypted entries or unknown packing methods can still be listed.
- An entry that cannot be unpacked does not stop the `dex` commands, unless it is called `.dex`.
- If a ProGuard folder has several files of one kind without the usual names, biopsy takes the first
  by name. apkanalyzer takes the one that the file system lists first.
- With `--human-readable` the decimal sign is always a point. apkanalyzer uses the one of your
  language.

## License

[MIT](LICENSE)
