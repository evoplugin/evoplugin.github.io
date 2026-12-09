Evolution
=========
Independent iOS package repository: https://evoplugin.github.io/
Repository identity: Evolution. Avatar: variant 2 (abstract white swirl).

web/: website sources.
scripts/build-repository.mjs: validates real DEB metadata and builds APT indexes and their hashes.
native/: reproducible IosHelper adaptation from the pinned upstream revision, icon and AGPL license.
amber/: Amber+ flashlight mode tweak and preferences.
BootManager was removed from publication at the owner request. Its automatic build is disabled; source history is retained.
iconcustom/, gestures/: quarantined investigations; not available through APT.
packages/: built packages. Only non-quarantined versions enter the generated public source.
source-archives/: corresponding source for released native builds.
metadata/releases.json: published version histories for Sileo and Zebra.
metadata/quarantine.json: package and version publication blocks.

Local repository generation: node scripts/build-repository.mjs
Repository policy checks: node scripts/tests/repository-policy.mjs (full APT checks require dpkg).
Native builds: macOS + Xcode + CocoaPods + ldid + dpkg; bash native/build.sh
GitHub Actions builds the app and publishes the repository.
The previous NuloraOS site is preserved on backup/nuloraos-before-evolution-20261208.
