# Source and licences

This repository holds the recipe that builds the ThabiPhone engine from the
public source code of the Android Emulator. It contains no Google SDK binaries.

The engine is licensed under the licences of its parts, including GPL-2.0 for
QEMU. The notices that come with the source are kept in every package.

- `default.xml` pins every source project to an exact commit.
- `patches/` holds every change made to that source.
- `scripts/source-archive.py` packs the complete corresponding source. Every
  public release of the engine must be published together with that archive.

The packages built now are trial builds for testing. They are not a release.

This is an independent project. It is not made or endorsed by Google.
Android is a trademark of Google LLC.
