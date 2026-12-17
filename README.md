<p align="center"><img src="docs/icon.png" width="120" height="120" alt="Forma app icon"></p>

<h1 align="center">Forma</h1>

<p align="center">Place a window with a shortcut or drag it to the edge of a display. On a portrait screen, thirds become rows automatically.</p>

<p align="center">macOS 14+ · English and Swedish · No third-party packages · MIT</p>

## Requirements

- macOS 14 or later. Forma is developed on macOS 27.
- Xcode 26 or later to build, for the Icon Composer icon.

## Install

There is no prebuilt release, so build it from source:

```sh
git clone https://github.com/uxsmedjan/forma.git
cd forma
./build.sh --install
```

`--install` builds the app for your Mac, copies it to `/Applications` and starts it. Forma runs in the menu bar and has no Dock icon. The build uses an ad hoc signature.

## First use

Quit Nudge Local first if it is running. Forma waits for it to quit before registering shortcuts or monitoring window drags.

1. In Forma, choose **Allow window control in Accessibility**.
2. In System Settings → Privacy & Security → Accessibility, allow Forma.
3. Focus an ordinary window and press **Control–Option–Left**.
4. Press **Control–Option–Delete** to restore its previous frame.

## Layouts

| Hold these keys | Press | Result |
| --- | --- | --- |
| Control–Option | Arrow | Left, right, top or bottom half |
| Control–Option | U / I / J / K | Top left, top right, bottom left or bottom right |
| Control–Option | D / F / G | Left, middle or right third. On portrait displays, top, middle or bottom. |
| Control–Option | E / R / T | Two thirds in the same directions |
| Control–Option | Return / C / Delete | Maximize, center or restore |
| Control–Option–Command | Left / Right | Move to the previous or next display |

Choose **Sixths** to place the focused window in a grid of two columns and three rows. On a portrait display, hold **Shift** and drag the title bar to the left or right edge at the height of the desired row. Release the mouse when the preview highlights the cell. Assign shortcuts for the six positions in **Settings → Shortcuts**. They start unassigned.

Drag the title bar toward an edge or corner to see a placement preview. The top edge maximizes on a landscape display. On portrait displays the top and bottom edges select halves. Repeat a side placement on a window that already fits the target to move to the facing edge on an adjacent display.

Use **Settings → Layout** to save a custom size in points. Choose **Custom size** from the menu to apply it. **Shortcuts** lets you assign a shortcut, reset it or check for conflicts. Use **Exclude** in the menu to ignore the frontmost app. Restore it from **Settings → Excluded apps**.

<img src="docs/settings.png" width="502" alt="Forma settings for dragging and custom sizes">

## Access and limits

Forma uses the macOS Accessibility API to move and resize the focused window. It observes mouse drags and releases while edge snapping is on. Carbon registers only assigned global shortcuts. The shortcut editor reads keys locally while you assign a shortcut.

The app keeps recent restore frames in memory. It stores shortcut choices, exclusions and layout preferences locally. It uses no private SkyLight fallback. Some apps restrict position or minimum size. Full-screen windows and apps without accessible windows may ignore placement requests. If another window manager responds to the same drag or shortcut, pause one of them.

## Origin

Forma adapts the MIT-licensed Nudge layout calculations, drag zones, shortcut definitions, preferences and tests. The project includes new window handling, native controls, English and Swedish text, and original artwork. The [credits](THIRD_PARTY_NOTICES.md) and [license](LICENSE) preserve the upstream attribution.

## Updates and removal

Choose **Open at Login** if you want the app to start when you sign in. The app has no automatic updater, telemetry, account or network service.

To update, run `git pull --ff-only` and `./build.sh --install` again. macOS may ask you to grant permissions again after a locally signed rebuild.

1. Turn off **Open at Login**.
2. Quit Forma.
3. Move the app to the Trash.
4. Remove its Accessibility entry in System Settings if you granted access.

## Development

Run `swift test` for the tests and `./build.sh` to build `build/Forma.app` without installing it. See [security and privacy](SECURITY.md) before you report a problem.

## License

See the [MIT license](LICENSE) and [third-party notices](THIRD_PARTY_NOTICES.md). The build copies both files into the app bundle.
