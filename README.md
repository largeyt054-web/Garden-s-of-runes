# Gardens of Runes

A landscape Android prototype in Godot 4.5.1. Name and style your gardener, watch the animated preview, then save and explore Rune Meadow. Wind moves the grass, your footsteps part it, and the blades spring back along your trail.

- Android: drag your left thumb in the lower-left area to walk.
- Desktop: use WASD, the arrow keys, or the on-screen stick.
- Tap pause to save your location or return to the title. The game also saves your location periodically while you move.
- Use **Customize gardener** on the title screen to update your character.

Open `project.godot` in Godot 4.5.1 and press **F5** to play.

## Android builds

The **Android APK** workflow produces a signed debug APK. Download the artifact from the completed Actions run and extract `Gardens-of-Runes.apk`.
 Debug APKs signed with different keys require a fresh install. Keep a copy of your signing key if you plan to update an installed build.

For a local build, install the matching Godot Android export templates, point the Godot editor at your JDK and Android SDK, and export the **Android** preset in debug mode. The APK includes ARM64 for phones and x86_64 for emulators.
