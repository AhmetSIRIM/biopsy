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

So far: `apk summary`, `apk file-size`, `apk download-size`, `files list`, `files cat`, and every
`manifest` and `resources` command. `biopsy --help` lists them with their options.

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
- The decimal sign is always a point, in sizes, values and XML. apkanalyzer uses the one of your language.
- A decimal value above 10^19 can, in rare cases, end in another digit, because Java's own
  arithmetic overflows there.
- `manifest permissions` needs no `aapt`. It also answers for some manifests that `aapt` refuses, such
  as one whose version code is a reference.
- `resources xml` does not care what the APK is called. apkanalyzer wants a name that ends in `.apk`.
- Damage in a part that a command does not need is not noticed, and permission names are printed
  with odd characters such as NUL.
- What no real file has is refused: XML longer than 64 MiB as text or with more than 256 namespaces,
  a manifest with elements inside elements over more than 4096 levels, more than 16 MiB of names behind
  `manifest permissions`, a resource table with more than 65536 packages, a value longer than 64 MiB, a
  list of names or values longer than 1 GiB, and a type whose resources share their values so often
  that more than 1 GiB would be read.
- For the manifest commands, some rare mistakes in the XML text that Java notices are not noticed, such
  as a second prefix for the same address.

## License

[MIT](LICENSE)
