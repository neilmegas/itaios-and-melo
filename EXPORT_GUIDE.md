# Export Guide: Windows and macOS builds for Steam and Epic

This guide explains how to turn the Godot project into a game players can install: a Windows `.exe` and a macOS `.app`.
It also covers uploading them to Steam and the Epic Games Store.
You need **Godot 4.3** (the same version the project targets, CLAUDE.md §3), the Standard edition, not .NET.

> **Before every release build** run `python3 tools/validate_data.py --release`. It must end with `0 error(s)`, and it
> also lists any art or audio that is still missing. Then work through the release checklist in CLAUDE.md §12.

---

## 1. One-time setup

1. **Install the export templates.**
   - Open the project in Godot.
   - Go to **Editor → Manage Export Templates → Download and Install**.
   - Wait until it says the templates for 4.3 are installed.
2. **Set the version.**
   - Go to **Project → Project Settings → Application → Config → Version**, for example `1.0.0`.
   - The title screen shows it in the bottom-right corner, so you can always tell which build someone is playing.
3. **Make the game icons.**
   - Windows needs an `.ico` file (256×256, with smaller sizes inside).
   - macOS needs an `.icns` file (1024×1024).
   - Keep them outside `art/`, for example in a new `icons/` folder, so the pixel-art importer leaves them alone.

---

## 2. Windows (`.exe`)

1. Open **Project → Export…**, click **Add…** and pick **Windows Desktop**.
2. Set these options:

   | Where | Setting | Value |
   |---|---|---|
   | Options → Binary Format | Embed PCK | **On**. This gives one `.exe` with no separate `.pck` file. |
   | Options → Binary Format | Architecture | `x86_64` |
   | Options → Application | Icon | your `.ico` |
   | Options → Application | Company Name, Product Name, File/Product Version | your studio, `Itaios & Melo`, the version from step 1.2 |
   | **Resources** tab | Export Mode | Export all resources in the project |
   | **Resources** tab | Filters to export non-resource files/folders | **`*.json`** (without this the game ships with **no story data**) |
   | **Resources** tab | Filters to exclude files/folders from the project | `*.md` |

   - If the export window warns about **rcedit**, the icon and version details can't be written into the `.exe`. Install
     rcedit and set its path in **Editor → Editor Settings → Export → Windows**.
3. Click **Export Project…**.
   - **Untick "Export With Debug"**. A release build removes the F9 DebugConsole (CLAUDE.md §11).
   - Save it as `builds/windows/ItaiosAndMelo.exe`. The `builds/` folder is ignored by Git.
4. **Test it.** Double-click the `.exe`. The title screen appears. Start a new adventure, play for a minute, quit, then
   start the game again: **Continue** must bring you back. Press F9: nothing happens.
5. **Code signing (recommended).** Without it, Windows SmartScreen warns players about an "unknown publisher".
   - Buy a code-signing certificate.
   - In the preset, open **Options → Codesign**: tick **Enable**, choose the certificate (`.pfx`) and its password, and
     set the `signtool` path in Editor Settings.
   - Signing is simplest from a Windows PC.

---

## 3. macOS (`.app`)

1. In **Project → Export…** click **Add…** and pick **macOS**.
2. Set these options:

   | Where | Setting | Value |
   |---|---|---|
   | Options → Binary Format | Architecture | **`universal`** (Intel and Apple Silicon) |
   | Options → Application | Icon | your `.icns` |
   | Options → Application | Bundle Identifier | a reverse domain you own, e.g. `com.yourstudio.itaiosandmelo` (never change it after release) |
   | Options → Application | Short Version / Version | the version from step 1.2 |
   | **Resources** tab | the same two filters as Windows | **`*.json`** to export, `*.md` to exclude |

3. **Code signing and notarization** are needed for macOS to open the game without a security warning (CLAUDE.md §12).
   - You need a paid Apple Developer account and a **Developer ID Application** certificate.
   - In **Options → Codesign**, choose **Xcode codesign** (on a Mac) and your certificate. Turn on **Hardened Runtime**.
   - For the Steam build, also tick these two entitlements:
     - **Allow DYLD Environment Variables**
     - **Disable Library Validation**

     The Steam overlay needs both.
   - In **Options → Notarization**, choose **Xcode notarytool** and enter your Apple ID, Team ID and an app-specific
     password. Godot sends the build to Apple and staples the result.
4. Click **Export Project…** with **"Export With Debug" unticked**.
   - On a Mac, save it as `builds/macos/ItaiosAndMelo.app`.
   - On Windows or Linux, export a `.zip` instead. Unzip it on a Mac, then sign and notarize it there (Xcode's tools
     only run on a Mac).
5. **Test it** on both an Intel and an Apple Silicon Mac if you can, with the same checks as Windows step 4.

---

## 4. Where saves and settings live

The game writes only inside its user folder (`application/config/custom_user_dir_name = ItaiosAndMelo`):

| | Windows | macOS |
|---|---|---|
| Folder | `%APPDATA%\ItaiosAndMelo\` | `~/Library/Application Support/ItaiosAndMelo/` |
| Profiles | `saves\slot_1.json` … `slot_3.json` (+ `.bak` backups) | `saves/slot_1.json` … `slot_3.json` (+ `.bak` backups) |
| Settings | `settings.cfg` | `settings.cfg` |

**Sync only `saves/*.json` with the cloud.** Settings such as fullscreen and volume belong to each computer, and the
`.bak` files are local safety copies.

---

## 5. Steam

1. **Create the app** in the Steamworks partner site.
   - Under **SteamPipe → Depots**, add one depot for Windows and one for macOS, and set each depot's operating system.
2. **Launch options** (**Installation → General**):
   - Windows: `ItaiosAndMelo.exe`
   - macOS: `ItaiosAndMelo.app`
3. **Steam Cloud** (**Application → Steam Cloud**): turn on Auto-Cloud with these two root paths:
   - Root `WinAppDataRoaming`, subdirectory `ItaiosAndMelo/saves`, pattern `*.json`, OS Windows.
   - Root `MacAppSupport`, subdirectory `ItaiosAndMelo/saves`, pattern `*.json`, OS macOS.
4. **Achievements** (**Stats & Achievements → Achievements**): add one per entry in `data/achievements.json`.
   - The **API Name** must match the achievement's `steam_api_name`. The default is `ACH_` plus the ID in capitals,
     for example `ACH_CH1_CLEAR`.
   - Copy the name and description, and upload a 256×256 icon (locked and unlocked).
   - Publish the changes.
5. **Upload a build.**
   - Use the SteamPipe tools from the Steamworks SDK (`tools/ContentBuilder`). Point each depot's content root at
     `builds/windows/` or `builds/macos/`, then run `steamcmd` with your `app_build` script.
   - Set the new build live on a beta branch first, install it through the Steam client and test it before making it
     the default.

## 6. Epic Games Store

1. In the **Epic Developer Portal**, create the product and one artifact per platform (Windows, Mac).
2. **Upload** each build with Epic's **BuildPatchTool** (`-mode=UploadBinary`).
   - `-BuildRoot` is `builds/windows/` or `builds/macos/`.
   - `-AppLaunch` is `ItaiosAndMelo.exe` (Windows) or `ItaiosAndMelo.app/Contents/MacOS/Itaios & Melo` (macOS: check the
     exact executable name inside the bundle).
   - Then assign the binary to a label (for example a test label) in the portal.
3. **Cloud saves:** in the artifact's cloud-save settings, add the `ItaiosAndMelo/saves` folder from the table in
   section 4, using the portal's path variables for AppData (Windows) and Application Support (macOS).
4. **Achievements** (**Game Services → Achievements**): add one per entry in `data/achievements.json`.
   - The **achievement ID** must match its `epic_id`. The default is the ID itself, for example `ch1_clear`.

---

## 7. Connecting the store achievements (later)

The game already tracks every achievement locally, saves it in each profile and shows the "Achievement unlocked!" card.
Two functions in `src/autoload/AchievementManager.gd` are the **only** place the game talks to a store:

- `_sync_steam(id)`: commented example code for **GodotSteam**.
- `_sync_epic(id)`: a sketch for an **Epic Online Services** wrapper.

Both stores need a GDExtension, and CLAUDE.md §2 does not allow plugins yet. Once the owner approves one (CLAUDE.md
§13, Q1):

1. Add the extension to the project, for example GodotSteam's GDExtension in `addons/`.
2. Make **one export preset per store** (for example "Windows Steam" and "Windows Epic"), each with only its own extension.
3. Fill in the matching function. It reaches the SDK through `Engine.get_singleton()`, so the other store's build still
   runs without it.
4. Test with Steam's or Epic's developer tools that each unlock reaches the store. Saved unlocks are sent again each
   time a profile loads, so an unlock earned offline is never lost.

## 8. Final checks before pressing "Release"

- `python3 tools/validate_data.py --release`: 0 errors.
- Play through Chapter 1 in the **exported** build on both platforms with a fresh user folder (delete the folder from
  section 4 first). Check:
  - New Adventure, Continue and Profiles all work.
  - Settings stick after a restart.
  - F11 works, and F9 does nothing.
- The title screen shows the right version number.
- Steam and Epic: cloud saves move a profile from one computer to another.
