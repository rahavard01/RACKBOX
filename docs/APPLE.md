# RACKBOX for Apple devices

The Apple workflow generates Flutter 3.35.6 hosts with the runner’s stable Xcode and the native RackOverview extension. Deployment targets are iOS 15 and macOS 12. The workflow packages an unsigned iOS application and a development Mac application. These are build checks, not store submissions.

## Signing

1. Use a Mac with Xcode, CocoaPods, Flutter 3.35.6, Python 3 with Pillow and the Ruby xcodeproj gem. On a clean checkout, set TARGET_OS to ios or macos and run the preparation commands in the Apple workflow once per fresh host.
2. Open the generated Runner workspace. Select the Apple Developer team for Runner and RackOverview. Confirm ownership of com.rahavard01.rackbox and com.rahavard01.rackbox.overview before signing.
3. Register the shared group on both targets. The iOS group is group.com.rahavard01.rackbox. The Mac group uses the team identifier prefix followed by com.rahavard01.rackbox.overview. Verify Keychain access on Runner and sign the extension and enclosing app with matching profiles.
4. Test from an installation on real hardware before distribution. Check cold launch, failed and successful authentication, timed locking, app switcher cover, file picker permissions, SSH trust prompts, suspended connections and widget sharing and removal. Verify the signed archive and privacy declarations before store submission.

## Review

The Workspace captures workflow uses a test entry point with fictional profiles and simulated authentication labels. Production builds use lib/main.dart. Images show the in-app surface without outer OS controls. Card PNGs come from the renderer used by the widgets.
