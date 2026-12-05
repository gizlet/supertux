# SuperTux for Gizlet OS

SuperTux v0.7.0.1 is packaged for the Gizlet OS R36S. Bazel pins the official
source archive and Debian packages by checksum. The build applies the
[handheld patch](game/handheld.patch) and calls upstream CMake.

Open SuperTux on the Gizlet Store or install the ARM64 `.gzl` using
`gizlet install FILE.gzl`. Controls are listed in `gizlet.toml` and resolved at
launch through `/usr/bin/gizlet input resolve --sh`, generating both
`SDL_GAMECONTROLLERCONFIG` and SuperTux's keyboard bindings from the active
Gizlet input configuration. The launcher uses SDL KMS/DRM and OpenGL ES at
640×480 with the active Gizlet runtime 1 graphics libraries. The handheld uses a
wider game view to keep scripted action visible. Press START to pause or skip a
cutscene. Progress and settings are kept in the current Gizlet profile's save
directory.

## Build and test

Use Bazel 9.3.3 and Python 3.11 or newer. Gizlet OS's build rules support
Apple Silicon and ARM64 Linux. On Linux install `build-essential`,
`squashfs-tools`, and `uidmap`, and enable user namespaces.

```sh
./scripts/dev.sh build
./scripts/dev.sh test
./scripts/dev.sh package
```

`build` makes the upstream install archive. `test` checks the launcher scripts
and input-mapping tests, builds the runtime, and checks that the bundled binary
loads its data. `package` writes the installable archive to `dist/`.

`run` works on ARM64 Linux after installing the required development
libraries and uses the display session of that machine. The `.gzl` is
specific to Gizlet OS because its launcher mounts a Linux runtime and
uses DRM and ALSA. For Windows and macOS, use SuperTux's upstream builds.

## Releases and sources

Every push to `main` publishes `<version>-dev.<run number>` to the Store's dev
channel. Push `v<version>` on a commit in `main` to publish the stable release.
The version in `gizlet.toml` consists of the upstream series and the packaging
revision. Pull requests and branch dispatches only build and test.

The release's `NOTICE.md` identifies the source archives, credits and license
files. `LICENSE` contains the port's GPL text.

Each release includes the original upstream source archive and the exact
Debian source archives used for the bundled runtime. The tagged repository
contains the port's build instructions and launcher. The package retains
upstream credits and license documentation, and Debian copyright notices.
