<img src="assets/icon.png" alt="ThabiPhone's icon: a phone that shows a sunset at a lake" width="96">

# ThabiPhone engine

**The virtual phone inside [ThabiPhone](https://github.com/Mphoola/thabiphone).** This repository holds the recipe that builds it: the open-source Android Emulator and `adb` for Macs with Apple Silicon, from public source with every version pinned.

Maintained by [Mphoola](https://github.com/Mphoola). The Android Emulator itself is the work of Google, the QEMU project and many others, see [Licences and credits](#licences-and-credits).

> [!NOTE]
> You want to use Android on your Mac? Then you need [ThabiPhone](https://github.com/Mphoola/thabiphone), not this repository. The engine has no window of its own there and is made to be used by the app.

**Contents:** [How it fits together](#how-it-fits-together) · [What is different](#what-is-different) · [Versions](#versions) · [Use it in ThabiPhone](#use-it-in-thabiphone) · [Build it](#build-it) · [What is in here](#what-is-in-here) · [Limits](#limits) · [Security](#security) · [Licences and credits](#licences-and-credits)

## How it fits together

```mermaid
flowchart LR
    recipe["<b>This repository</b><br/>pinned source, patches"] -->|"GitHub Actions"| engine
    you([You]) <--> app
    subgraph mac [Your Mac]
        app["<b>ThabiPhone</b><br/>windows, dock, settings<br/>Rust, Tauri, Vue"]
        engine["<b>Engine</b><br/>a virtual phone<br/>Android Emulator, QEMU"]
        android["<b>Android 14</b><br/>downloaded from Google"]
        app <-->|"pictures, input, adb"| engine
        engine --- android
    end
```

- **[ThabiPhone](https://github.com/Mphoola/thabiphone)** is the app you see. It starts and stops the engine, shows Android's picture and sends it your clicks and keys.
- **The engine** is the virtual phone. It uses Apple's hypervisor, so Android's ARM code runs directly on the processor.
- **Android** is not part of either. It comes from Google, after you have accepted Google's licence.

## What is different

Two changes were made for ThabiPhone. Each is one patch:

| Change | Why | Patch |
| --- | --- | --- |
| **Android gets a random seed at start** | Android's `init` waited about four seconds until the kernel had collected random numbers. A full start of the engine went from 11.3 to 6.7 seconds. | [0002](patches/common/0002-give-android-a-random-seed.patch) |
| **The space of deleted files goes back to the Mac** | What Android deleted stayed in the phone's disk file for good. In a test, the disk file was 5865 MB with a big file in it, and 4675 MB after deleting that file. | [0003](patches/common/0003-give-back-the-space-of-deleted-files.patch) |

The start times are the medians of four starts each, on a MacBook Air M2 with 8 GB, Android 14 with the Play Store, 2 GB and 2 cores. The method and all runs are in ThabiPhone's [Performance](https://github.com/Mphoola/thabiphone/blob/main/docs/performance.md).

**adb** is built here too, so that ThabiPhone does not need Google's Android SDK.

The other patches make the emulator build and pass its own tests on current Macs. They come unchanged from [lineageos-avd/android-emulator](https://github.com/lineageos-avd/android-emulator).

## Versions

| Engine | Recipe | Used by ThabiPhone | New |
| --- | --- | --- | --- |
| 35.3.8, [build 3](https://github.com/Mphoola/thabiphone-engine/actions/runs/51795407216) | `4384772` | 0.1.6 and later | Gives the space of deleted files back |
| 35.3.8, [build 2](https://github.com/Mphoola/thabiphone-engine/actions/runs/51557182497) | `93589ab` | 0.1.0 to 0.1.5 | Random seed at start |
| 35.3.8, [build 1](https://github.com/Mphoola/thabiphone-engine/actions/runs/51319467628) | `4f14452` | Only during development | First build |

[adb 37.0.1](https://github.com/Mphoola/thabiphone-engine/actions/runs/51409063680), recipe `df74a78`, goes with all of them.

The commits of this repository were renumbered on 25 December 2026, with the same files. The builds above name the earlier numbers: `d64fa7c` (build 3), `37eabca` (build 2), `7101b6f` (build 1) and `8aaafa1` (adb).

## Use it in ThabiPhone

ThabiPhone's installer already contains the engine. You only need these steps to build ThabiPhone from source. They use GitHub's command line tool, [`gh`](https://cli.github.com), because GitHub gives build results only to people who are signed in.

In the folder of ThabiPhone:

```bash
mkdir -p src-tauri/target/engine-trial/download src-tauri/target/engine-trial/adb/download
```

```bash
gh run download 51795407216 -R Mphoola/thabiphone-engine -n engine-darwin-aarch64 -D src-tauri/target/engine-trial/download
```

```bash
gh api repos/Mphoola/thabiphone-engine/actions/artifacts/17694014019/zip > src-tauri/target/engine-trial/adb/download/adb-darwin-aarch64.zip
```

```bash
npm run engine
```

The last command compares both packages with the checksums in ThabiPhone's `scripts/engine.js`, leaves out what ThabiPhone does not use, such as 32-bit Android, build tools and software drawing, and puts the rest into `src-tauri/engine`. More in ThabiPhone's [Development](https://github.com/Mphoola/thabiphone/blob/main/docs/development.md).

GitHub deletes these packages 90 days after the build: adb on 23 March 2027, and build 3 on 25 March 2027. After that you have to build them yourself, and the checksums in `scripts/engine.js` have to be changed to those of your build.

## Build it

### On GitHub

Fork this repository and start **Engine trial build** or **adb build** under Actions. The engine takes about two and a half hours on a standard GitHub Mac, adb about ten minutes. The engine's own unit tests run as part of the build. The results are the artifacts `engine-darwin-aarch64` and `adb-darwin-aarch64`.

### On your own Mac

For the engine you need Apple Silicon, Xcode, [Nix](https://nixos.org) and at least 100 GB free on a case-sensitive volume:

```bash
nix develop
python3 scripts/sync.py --source ../engine-source --manifest-url "$(git remote get-url origin)" --revision main
python3 scripts/build.py --source ../engine-source --target darwin-aarch64 --out ../engine-out --dist dist
```

For adb you need the Xcode Command Line Tools and, from Homebrew, `cmake ninja pkgconf pcre2 googletest`:

```bash
bash adb/build.sh ../adb-work package
bash adb/check.sh package
```

## What is in here

| | |
| --- | --- |
| `default.xml` | Every source project, pinned to an exact commit |
| `upstream.json` | The branch and commit of Google's emulator: `emu-36-1-release` |
| `patches/` | Every change made to that source |
| `scripts/` | Get the source, build, check the package and collect the matching source |
| `adb/` | Build and check adb |
| `.github/workflows/` | Both builds on GitHub |

Every engine package names its source projects, patches and checksums in `hub-provenance.json` and `hub-source-manifest.xml`.

## Limits

- Only Macs with Apple Silicon. Some scripts know other systems, but nothing else is built or tested here.
- ThabiPhone has tested this engine with Android 14 and Android 17 only.
- The packages are test builds and not signed with an Apple Developer ID. There is no published release yet.

## Security

Found a security problem? Please open an [issue](https://github.com/Mphoola/thabiphone-engine/issues) that only says so, without the details, and you will be told where to send them. Problems in the Android Emulator itself belong to [Google](https://issuetracker.google.com).

## Licences and credits

The changes made here are Copyright (C) 2026 Mphoola. The recipe is under the [Apache License 2.0](LICENSE).

- **The recipe** is based on [lineageos-avd/android-emulator](https://github.com/lineageos-avd/android-emulator) at commit `81074a07436fa6be0aba1862f10728efdbbc0d39` (Apache-2.0). Changed here: only the Apple Silicon build is kept, `sync.py` must be given the recipe's address, the Linux part of `flake.nix` is removed, and the two patches above, the adb build, the workflows and the texts are new.
- **The engine** it builds is the [Android Emulator](https://android.googlesource.com/platform/external/qemu) by Google, which contains [QEMU](https://www.qemu.org). It has the licences of its parts, among them the GNU General Public License version 2 for QEMU. See [SOURCE_OFFER.md](SOURCE_OFFER.md).
- **adb** is part of Android (Apache-2.0) and is built with the files of [android-tools](https://github.com/nmeum/android-tools).
- **The icon** was drawn for ThabiPhone and is under the same licence as ThabiPhone's code, the GNU General Public License version 3.

This is an independent project. It is not affiliated with, or endorsed by, Google. Android is a trademark of Google LLC.
