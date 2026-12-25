# Zonewright

Zonewright is a free menu bar app that places windows for you. You draw zones on your display, then put windows into them by dragging, from the menu bar or with the keyboard.

<p align="center">
  <img src="docs/images/drag-to-zone.gif" width="1000" alt="A mail window is dragged with Shift held. The three zones of the display light up in turn as it passes over them, and it fills the large one on the left when it is dropped. A calendar window then goes into the zone at the top right, and three windows fill the display side by side.">
</p>

It needs macOS 26 or newer.

## What it does

- **Drag to a zone.** Hold Shift while you drag a window. The zones show up, and the window lands in the one you drop it on. Also hold Control to cover several zones.
- **Snap at the edges.** Drag a window to a side or corner of the screen for a half or a quarter. The top edge fills the screen.
- **Use the panel.** Click the icon in the menu bar for a picture of your zones. Click one to put the window in front there, or switch to another layout.
- **Use the keyboard.** Control Option 1 to 9 puts the window you are using into that zone. Other shortcuts step it from zone to zone, center it, fill the screen or move it to another display. You can change them all.
- **Use the green button.** Rest the pointer on a window's green button and pick a zone.
- **Draw your own layouts.** Start blank, from a template, or from the windows you have open. Give each display, and each Space, its own layout.
- **Resize side by side.** Drag the line between two snapped windows to resize both.
- **Save scenes.** Save where your windows are and put them back later.
- **Set app rules.** Ignore an app, or open its new windows in a zone.
- **Switch display profiles.** Zonewright can change layouts when you plug in or unplug a display.
- **Dim the rest.** Focus Mode dims everything but the window you are using.
- **Share layouts.** Copy a layout as a web link or save it to a file. Zonewright can also import FancyZones layouts and Rectangle shortcuts.

There is no account, no payment and no tracking.

## What it costs

Nothing. We did think about charging you to put a rectangle inside another rectangle, but could not say it with a straight face.

| App | Price | Can you read the code? |
| --- | --- | --- |
| **Zonewright** | **$0** | **Yes, all of it** |
| Magnet | $4.99 | No |
| MacZones | $9.99, once your 14 days are up | No |
| Rectangle Pro | Paid, once your 10 days are up | No |
| Moom | $15 | No |

- There is no Zonewright Pro. The pro features are just called the features.
- There is no license key to lose, and no trial. Your windows will still know where to go on day 15.
- If a window only feels properly snapped once you have paid for it, the four apps above will be glad to help.

To be fair, they are good apps, and their makers like to eat too. The free Rectangle and MacsyZones are open source like this one, so they get no jokes, only a nod.

<sub>Prices in US dollars, as seen in December 2026. The names belong to their owners, who had no part in this and may not find it funny.</sub>

## How it looks

### Cover several zones

Hold Control as well as Shift, and the window takes every zone you pass.

<p align="center">
  <img src="docs/images/cover-two-zones.gif" width="1000" alt="A timetable window is dragged with Shift held onto the zone at the top right. With Control held too, the zone below lights up as well, and the window fills both when it is dropped.">
</p>

### The panel in the menu bar

Rest on a layout to see its zones. Click a zone to put the window in front there.

<p align="center">
  <img src="docs/images/panel.gif" width="1000" alt="A click on the menu bar icon opens a panel with a picture of the display and its zones. Resting on the layout Writing shows its three columns in the picture. A click on zone 1 moves the timetable window there, and the panel closes.">
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-dark.png">
    <img src="docs/images/panel-light.png" width="420" alt="The panel: a picture of the display with three zones and the window in front in zone 3, four layouts with their names, buttons to fill, gather, reset sizes and turn on Focus Mode, and links to the layouts and the settings.">
  </picture>
</p>

### Layouts

One click on a layout uses it. The pencil opens it in the editor, where you move the edges of zones, or split and join them.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/layouts-dark.png">
    <img src="docs/images/layouts-light.png" width="860" alt="The Layouts tab: the display with the layout it uses, cards for the layouts Work day, Writing, Side by side and Research, and a row of templates to start from.">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="860" alt="The editor with the layout Work day. Zone 1 is selected, with handles on its sides and corners, and a bar below offers to split, join, duplicate or delete it.">
  </picture>
</p>

### Settings

Settings are the second tab of the same window. Under Snapping you choose the keys to hold, the gap between windows, and the other ways to snap.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/snapping-dark.png">
    <img src="docs/images/snapping-light.png" width="860" alt="The Snapping settings: a picture of a window dragged over two zones, sliders for the highlight, the gap and the margin, the two keys to hold, and switches for edges and corners, the green button and dragging from anywhere.">
  </picture>
</p>

## Install

1. Open the [releases page](https://github.com/advenimus/Zonewright/releases) and download the newest `.dmg` file. If the page is empty, the first release is not out yet, and you can build the app yourself as shown below.
2. Open the file and drag Zonewright onto Applications.
3. Open Zonewright. It appears in the menu bar, not in the Dock.

The download looks for a newer release once a day, and asks before it installs one. You can turn that off in Settings, under About.

## Give it access

macOS lets an app move other apps' windows only after you allow it. Zonewright shows the steps when you first open it, and has a button that opens the right page of System Settings.

- On macOS 27.3 and newer you can allow all apps or only the ones you choose.
- On older versions you turn Zonewright on in the Accessibility list.

This access is powerful. Zonewright uses it to notice when you drag a window, and to find, move and resize windows. You can take it away in System Settings at any time.

## Automation

The Shortcuts app has three actions: Move Window to Zone, Switch Layout and Run Scene. They act on the window in front.

Links can do the same, once you turn on Let links run actions in Settings, under Automation and then More options. It is off at first, as any web page can open a link.

- `zonewright://run/move-to-zone?zone=2`
- `zonewright://run/switch-layout?name=Halves`
- `zonewright://run/run-scene?name=Morning`

The first two also take `&display=`, with a display's name or its number from the left. Write a space in a name as `%20`.

## Build it yourself

You need Xcode 27.3 or newer. You need no certificate and no developer account.

```sh
git clone https://github.com/advenimus/Zonewright.git
cd Zonewright
open Zonewright.xcodeproj
```

Press Run. A build run from Xcode keeps its layouts apart from those of an installed copy, in the folder `Zonewright Development` in Application Support.

Your own builds have no automatic updates and no iCloud sync. Sync needs an Apple developer team.

### Keep access between builds

macOS forgets the access you gave after each rebuild, unless you sign with a certificate of your own:

1. Run `scripts/make-local-certificate.sh`. It adds a self-signed certificate to your login keychain and asks for your password. Skip this if you have an Apple developer team.
   Any program you run can sign with this key, and an app signed with it can use Zonewright's access. To undo it, run `security delete-identity -t -c "Zonewright Local Signing"` and remove Zonewright from the access list in System Settings.
2. Copy `Config/Local.example.xcconfig` to `Config/Local.xcconfig` and keep the option you want. Git ignores this file.

To put a Release build in `~/Applications`, run `scripts/install-local.sh`. Add `--build-only` to skip the copy.

## Contribute

Bug reports and pull requests are welcome. [Contributing](.github/CONTRIBUTING.md) says how, and [Security](.github/SECURITY.md) how to report a security problem in private. For a problem with the app, use Export next to Diagnostics in Settings, under About. The file holds no window titles.

Before you open a pull request, run the same check that GitHub runs:

```sh
scripts/check.sh
```

It runs the linter, the package tests, the share page's tests and the app builds. The share page's tests need Node 22 or newer. For the package tests alone, use `swift test --package-path ZonewrightKit`.

To look for gaps in the tests, install [muter](https://github.com/muter-mutation-testing/muter) and run `muter` in `ZonewrightKit`.

### Where things are

- `App/`: the menu bar app
- `ZonewrightKit/`: the local package. `ZoneModel` holds zones and layouts, `DesktopKit` is the only part that touches macOS windows, `Library` saves things in Application Support, and `Arranging` runs commands.
- `ZonewrightKit/Sources/DesktopSimulation`: the simulated desktop that tests use
- `ZonewrightKit/Sources/DesktopContract`: the checks that both the simulated and the real desktop must pass
- `ContractHelper/` and `FixtureApp/`: run those checks against real macOS
- `Config/`: build and signing settings
- `site/`: the web page behind layout links
- `docs/`: glossary, decisions, and [how a release is made](docs/making-a-release.md)

### Test against real macOS

The package tests use a simulated desktop. The same checks also run against real macOS:

```sh
scripts/contract-tests.sh --ask
```

A helper app opens a few test windows and moves only those. It needs access of its own. With `--ask` it prints the steps, opens the right page of System Settings, and waits up to 3 minutes for you to allow it. Leave out `--ask` once it has access.

Set up signing first, or macOS forgets that access after each rebuild. Do not use the Mac while it runs, because the test windows take focus. Real drags are apart, because they move your pointer: `scripts/contract-tests.sh --drag` runs only when nobody has touched the Mac for 5 minutes, and stops as soon as someone does.

This access is powerful, so remove the helper from the list when you are done.

## License

Zonewright is under the [GPL-3.0](LICENSE). It uses [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) and [Sparkle](https://github.com/sparkle-project/Sparkle), which have licenses of their own. You can read them all in Settings, under About.
