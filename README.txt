Evolution
=========
Independent iOS package repository: https://evoplugin.github.io/
Repository identity: Evolution. Avatar: variant 2 (abstract white swirl).

web/: website sources.
scripts/build-repository.mjs: validates real DEB metadata and builds APT indexes and their hashes.
native/: reproducible ReInstaller Pro adaptation from the pinned upstream revision, icon and AGPL license.
packages/: only actual successfully built packages are published here by the native build.
source-archives/: corresponding source for released native builds.

Local repository generation: node scripts/build-repository.mjs
Native builds: macOS + Xcode + CocoaPods + ldid + dpkg; bash native/build.sh
GitHub Actions builds the app and publishes the repository.
The previous NuloraOS site is preserved on backup/nuloraos-before-evolution-20261208.
