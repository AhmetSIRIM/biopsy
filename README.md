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
- A missing file is an error for `apk file-size` and `apk download-size`. apkanalyzer prints `-1`
  and ends with 0.
- `files list --download-size` fails if a file in the APK cannot be unpacked. apkanalyzer prints
  `-1` for every file and ends with 0.
- A file whose sizes in the archive contradict each other is an error. apkanalyzer reads it anyway.
- `apk download-size` takes files up to 4 GiB.
- There are limits for archives inside archives, for the length of all paths and for the work of
  unpacking, because a small file can unfold without end. Past them you get an error, or an error
  line in place of the content of an inner archive.
- Global options may be repeated and may end with `--`.
- An APK that Java refuses, for example for its file names or for bytes around it, may still be
  read. The same goes for an archive inside it, which apkanalyzer then shows with an error line. The
  sizes of such files can differ.
- An APK with encrypted entries or unknown packing methods can still be listed.
- An entry that cannot be unpacked does not stop the `dex` commands, unless its name ends in `.dex`.
- `dex list` and `dex references` read only the start of a dex file that has an entry of its own, so
  damage behind it goes unnoticed.
- `dex packages` refuses types with impossible names, very long names, very many packages inside each
  other, and files that share their parts far too often. Small files could take endless work.
- `dex packages` stops with an error once it has printed far more than the dex files can explain. One
  very long name could fill the disk.
- If a ProGuard folder has several files of one kind without the usual names, biopsy takes the first
  by name. apkanalyzer takes the one that the file system lists first.
- ProGuard files have to be regular files. Lines in them that neither ProGuard nor R8 writes may be
  read in another way than by apkanalyzer.
- With `--human-readable` the decimal sign is always a point. apkanalyzer uses the one of your
  language.

## License

[MIT](LICENSE)
