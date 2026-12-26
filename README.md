# WolfSuite

All-in-one native macOS utility suite inspired by ZincWolf (macOS 14 Sonoma or later).

## Features Included
- **MenuBar & System Monitor**: Live CPU, Memory, Disk, Battery status, and **Keep Awake** toggle right in the menu bar.
- **Notch Island**: Floating top-center pill overlay with live timer, CPU %, Keep Awake toggle, and quick notes.
- **Clipboard Manager**: Background pasteboard watcher, searchable history, pin/favorite items, copy back on click, clear unpinned.
- **Window Tiles**: One-click Accessibility-based window snapping (Left Half, Right Half, Top Half, Bottom Half, Maximize, Center).
- **Quick Notes & Focus Timer**: Persistent quick note, To-Do checklist, and 25m/5m Pomodoro countdown timer.

## How to Build the `.dmg`

### Option 1: Build directly on your MacBook
Open Terminal inside the `WolfSuite` folder and run:
```bash
chmod +x scripts/build_dmg.sh
./scripts/build_dmg.sh
```
Your installer will be created at `dist/WolfSuite.dmg`. Open it and drag **WolfSuite** to **Applications**.

### Option 2: Build automatically with GitHub Actions (free)
1. Push this folder to a GitHub repository.
2. Open the **Actions** tab → **Build macOS DMG**.
3. Once it finishes, download the **`WolfSuite-macOS-DMG`** artifact (`WolfSuite.dmg`).

## First Launch Note
Because the app is ad-hoc signed (not notarized with a paid Apple Developer account), macOS Gatekeeper may ask you to confirm on first launch:
- Right-click `WolfSuite.app` → **Open** → **Open** (or allow it in **System Settings → Privacy & Security**).
- For **Window Tiles**, grant Accessibility access when prompted.
