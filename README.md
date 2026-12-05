# 2048 for reMarkable (AppLoad)

A colourful 2048 puzzle for the reMarkable Paper Pro Move (and other devices running [AppLoad](https://github.com/asivery/rm-appload)). Slide the tiles, merge matching numbers, and try to reach 2048.

## Features

- Colourful tiles, with a different colour for every value from 2 up to 4096 and beyond
- Swipe on the board, or use the Up / Left / Down / Right buttons
- One-step Undo
- 4x4, 5x5 and 6x6 boards, with a separate best score for each size (kept until the app closes)
- "Keep going" after you reach 2048
- No animations, so it behaves well on e-ink; the newest tile has a thicker outline

## How to play

Swipe (or press an arrow button) to slide every tile as far as it will go in that direction. When two tiles with the same number touch, they merge into one tile with double the value and add to your score. A new 2 or 4 appears after every move. The game ends when the board is full and no merges are possible.

## Requirements

- [xovi](https://github.com/asivery/xovi) with [AppLoad](https://github.com/asivery/rm-appload) installed on the tablet

## Install

1. Download `game2048-v1.0.0.zip` from the [Releases](../../releases) page and unzip it. You get a `game2048` folder.
2. Copy that folder to the tablet at `/home/root/xovi/exthome/appload/`. For example, with the tablet connected by USB and SSH enabled (replace the address if yours differs):

   ```
   scp -r game2048 root@10.11.99.1:/home/root/xovi/exthome/appload/
   ```

3. On the tablet, open AppLoad and tap **Reload**. 2048 appears in the list.

To update, delete the old `game2048` folder on the tablet, copy the new one, and tap **Reload**.

## Build from source

The app is a single QML file, `src/main.qml`. AppLoad loads it from a compiled Qt resource file, `game2048/resources.rcc`. After editing the QML, rebuild that file with Qt 6's `rcc` (for example, install `qt6-base-dev-tools` on Debian/Ubuntu):

```
sh src/build.sh
```

Then copy the `game2048` folder to the tablet as described above.

## Repository layout

```
game2048/           The app folder to copy to the tablet
  manifest.json       AppLoad manifest
  icon.png            Launcher icon
  resources.rcc       Compiled resources (contains main.qml)
src/
  main.qml            App source
  application.qrc     Resource list used by build.sh
  build.sh            Rebuilds game2048/resources.rcc
```

## License

MIT. See [LICENSE](LICENSE).
