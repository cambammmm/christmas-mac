# Christmas Mac
A native macOS overlay: falling snow, string lights, snow that piles up on the Dock, a snow plow truck with a flashing light that clears it, a tree, and Santa dropping presents.

![Christmas Mac on the Snowy Night wallpaper](screenshot.jpg)

**Build and run:** `./build.sh && open "Christmas Mac.app"` (macOS 13+, needs Apple's Command Line Tools). Control it from the 🎄 in the menu bar.

**How it works**
- `main.swift`: one borderless, transparent, click-through window per screen, above the Dock and menu bar, hidden in full-screen apps. Also the menu and finding the Dock.
- `Scene.swift`: the SpriteKit scene. Snow depth is a list of heights along the Dock; flakes add to it, it smooths itself out, and the plough clears it.
- `Art.swift`: all artwork, drawn in code. No image files.

**Test pictures without showing anything:** `"Christmas Mac.app/Contents/MacOS/ChristmasMac" --snapshot FOLDER 5,12,33`

**Wallpaper:** `wallpaper/Snowy Night.png` matches the lights. `make_wallpaper.py` draws it at any size (Python with numpy, scipy and Pillow).

Inspired by a TikTok by @mwbintelligence. The code and art here are original.
