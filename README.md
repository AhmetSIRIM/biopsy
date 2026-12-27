# biopsy

Looks inside an APK, fast. biopsy has the commands and the output of `apkanalyzer` from the Android
SDK, but it is one small program that starts at once and needs no Java. It is written in
[Blood](https://github.com/anomalyco/blood).

It also has a command of its own, which says what changed from one APK to the next, as Markdown for
a pull request:

```sh
biopsy apk diff NewPipe_v0.29.1.apk NewPipe_v0.29.2.apk
```

> ## APK size: +5.2 MB (11 MB → 16.2 MB, +47.6%)
>
> Largest growth: **native libraries +4.6 MB**, above all `lib/*/libsqliteJni.so` (new). Download: +2.9 MB.
>
> | | Before | After | Change |
> |---|--:|--:|--:|
> | Version | `0.29.1 (1015)` | `0.29.2 (1016)` | |
> | APK file | 11 MB | 16.2 MB | +5.2 MB |
> | Download (estimate) | 7.1 MB | 10 MB | +2.9 MB |
> | Methods defined | 65,538 | 68,599 | +3,061 |
> | Method references | 75,742 | 79,633 | +3,891 |
>
> ### Where
>
> | Part | Before | After | Change |
> |---|--:|--:|--:|
> | Native libraries | 36.5 KB | 4.7 MB | +4.6 MB |
> | Code | 4.8 MB | 5.2 MB | +448.6 KB |
> | Assets | 173.4 KB | 288 KB | +114.5 KB |
> | Signature and zip data | 195.6 KB | 235.3 KB | +39.7 KB |
> | Resources | 5.6 MB | 5.6 MB | -10 KB |
> | Other files | 222.5 KB | 222.4 KB | -121 B |

The report goes on with permissions, code by package, and files.

## Build

Install Blood, then:

```sh
blood build biopsy.main -o biopsy
```

## Commands

`biopsy --help` lists the commands with their options. These commands of apkanalyzer are not there
yet: `apk features`, `apk compare` and `dex reference-tree`.

`apk diff` puts classes with very short names into one row, because R8 names them anew in every build.
Give it the mapping files to see the real packages:

```sh
biopsy apk diff --old-mapping old/mapping.txt --new-mapping new/mapping.txt old.apk new.apk
```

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
- `dex packages` refuses types with impossible names, very long names and very many packages inside
  each other.
- `dex code` writes numbers with a point as Java does since version 19, for example `1.0E11f`. If
  apkanalyzer runs on an older Java, some of them get more digits there, such as `9.9999998E10f`.
- `dex code` refuses names with a line break in them, types with impossible names, and methods with
  more than a million labels, lines and variables. Some damaged classes and methods are still written
  that apkanalyzer refuses. If a class declares a member twice, both are shown, also with a mapping file.
- The `dex` commands stop with an error, maybe after a part of the output, once they have done far
  more work than real dex files of that size need. A small file could otherwise take endless time,
  memory and output.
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
- If a ProGuard folder has several files of one kind without the usual names, biopsy takes the first
  by name. apkanalyzer takes the one that the file system lists first.
- ProGuard files have to be regular files. Lines in them that neither ProGuard nor R8 writes may be
  read in another way than by apkanalyzer.

## License

[MIT](LICENSE)
