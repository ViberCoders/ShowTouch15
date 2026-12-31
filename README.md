<img src="assets/icon.png" width="96" alt="ShowTouch15 icon">

# ShowTouch15

Shows a dot wherever you touch the screen, always or only while recording.
Screen recording also works from the lock screen.
For rootless jailbreaks on iOS 15. Requires [Alderis](https://github.com/hbang/Alderis).

## Build

With [Theos](https://theos.dev):

    make package                        # arm64 (A9-A11)
    make package ARCHS="arm64 arm64e"   # adds A12+, needs Xcode's compiler

The included GitHub Actions workflow runs the second command on a Mac runner.

## Credits and license

Lock screen recording (`record/`) is adapted from
[RecordAnywhere](https://github.com/Muirey03/RecordAnywhere) by Muirey03. That repository has no
license file, and the iOS 15 method names come from lclrc's Dopamine build of it. The GPL-3.0 here does not cover it: get the authors' permission before sharing it.

Based on [ShowTouch](https://github.com/LonestarX91/ShowTouch) by LonestarX, rewritten for iOS 15
in December 2026. Licensed under GPL-3.0 (see LICENSE). The original author asks that code from it
stay open source, be credited, and not be used in paid tweaks.
