# ThabiPhone engine

Build recipe for the engine of ThabiPhone: the open source Android Emulator,
built from pinned public source. ThabiPhone's own code is not in this repository.

**Status:** trial. Only macOS on Apple Silicon is built.

## Build

GitHub builds the engine when the recipe changes, or when "Engine trial build"
is started by hand under Actions. The result is the artifact
`engine-darwin-aarch64`.

To build on your own Apple Silicon Mac you need Xcode, Nix and at least 100 GB
free on a case-sensitive volume:

```sh
nix develop
python3 scripts/sync.py --source ../engine-source --manifest-url "$(git remote get-url origin)" --revision standalone-engine
python3 scripts/build.py --source ../engine-source --target darwin-aarch64 --out ../engine-out --dist dist
```

## adb

`adb/build.sh` builds adb, the helper that installs and starts apps, from pinned
public source (Apache-2.0) with the CMake files of
[android-tools](https://github.com/nmeum/android-tools). GitHub builds it in the
workflow "adb build".

## Origin and licence

The recipe is based on
[lineageos-avd/android-emulator](https://github.com/lineageos-avd/android-emulator)
at commit `81074a07436fa6be0aba1862f10728efdbbc0d39` (Apache-2.0). Changes here:
only the Apple Silicon build is kept, the recipe address must be given to
`sync.py`, the Linux part of `flake.nix` is removed, and the workflow and texts
are new.

The recipe is Apache-2.0, see `LICENSE`. The engine it builds has other
licences, see [SOURCE_OFFER.md](SOURCE_OFFER.md).
