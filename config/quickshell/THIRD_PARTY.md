# Third-party design and code

This Quickshell config adapts design and code from the projects below. Both are MIT licensed,
and their notices are reproduced here as that licence requires.

| Here | Source | What was taken |
|------|--------|----------------|
| `common/Theme.qml`, `common/Anim.qml`, `common/Pill.qml` | [duxlabs-dev/dux-shell](https://github.com/duxlabs-dev/dux-shell) (formerly DankMaterialShell), `quickshell/Common/Theme.qml`, `StockThemes.js` | "Purple" dark palette, spacing and type scales, M3 expressive motion curves, pill and state-layer pattern |
| `bar/Workspaces.qml`, `bar/FocusedApp.qml`, `bar/Media.qml`, `bar/Tray.qml`, `bar/Battery.qml` | dux-shell `quickshell/Modules/DBar/Widgets/*` | Widget designs and behaviour, re-implemented standalone (the originals depend on dux-shell's settings and services) |
| `dock/Dock.qml` | [crawraps/widgets-collection](https://github.com/crawraps/widgets-collection) `widgets/dock/{Dock,DockItem}.qml` | Magnification model (falloff/scale/damp) and OutBack animation, restyled |

Fonts: Inter (OFL-1.1) and Material Symbols Rounded (Apache-2.0), installed from Arch packages.

---

dux-shell / DankMaterialShell

    MIT License

    Copyright (c) 2025 Avenge Media LLC

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.

crawraps/widgets-collection

    MIT License

    Copyright (c) 2025 careem

    (Same permission notice and warranty disclaimer as above.)
