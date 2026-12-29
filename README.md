# Calendar

Calendar with reminders. Part of [Leven OS](https://github.com/Leven-OS).

![Calendar](docs/screenshot.png)

## What it does
- Month view and list, repeating events, reminders
- Calendars added from a link (read only)
- Writing back to online calendars (CalDAV) is not done yet

## Layout
| Folder | Contents |
|---|---|
| `qml/` | month, day, event editing, adding a link |
| `src/` | window and data bridge |

Translations are in `translations/` folders; texts in code are English.

## Depends on
[design](https://github.com/Leven-OS/design) (elements and colours), [platform](https://github.com/Leven-OS/platform) (`calendar`).

## Install
Ubuntu 26.04. Download `leven-calendar` from [Releases](https://github.com/Leven-OS/calendar/releases) and `leven-design` from [design](https://github.com/Leven-OS/design/releases), then:

```bash
sudo apt install ./leven-design_*.deb ./leven-calendar_*.deb
```

Flatpak: no: the panel shows the same calendars, which a sandboxed app would keep to itself.

## Build and test
Ubuntu 26.04 with Qt 6 and KF6.

```bash
cmake -S . -B build -G Ninja && ninja -C build && ctest --test-dir build
```
The shared parts are downloaded from Leven-OS. To use local copies, add `-DPARTS=<folder with design and platform>`.
Click tests that need the whole system are in [leven](https://github.com/Leven-OS/leven).

## Before you change it
Look and behaviour: [9. Design language of the apps](https://github.com/Leven-OS/docs/blob/main/docs/specification/09-app-language.md). Shared elements belong to `design`, no private copies here.
The calendar core lives in [platform](https://github.com/Leven-OS/platform) (`calendar/`). Specification: [17. Calendar](https://github.com/Leven-OS/docs/blob/main/docs/specification/17-calendar.md).

Licence: GPL-3.0-or-later.
