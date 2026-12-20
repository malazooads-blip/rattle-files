# Rattle Files

A native Linux file manager with a built-in photo and video viewer. The application is written in [Rattle](https://github.com/anthropics/rattle) and uses GTK 3, GIO, GdkPixbuf, Cairo and GStreamer through its C interface.

[Download for Linux x86-64](https://github.com/malazooads-blip/rattle-files/releases/latest) · [Viewer source](src/media.rt) · [SVG icon](rattle-files.svg)

![Rattle Files browsing a demo folder](preview.png)

## التشغيل

مدير ملفات لنظام لينكس يفتح الصور والفيديو داخل التطبيق. نزّل حزمة لينكس من [صفحة الإصدارات](https://github.com/malazooads-blip/rattle-files/releases/latest)، وفكّ الضغط ثم شغّل `RattleFiles` مباشرة، أو شغّل `./install.sh` لإضافته إلى قائمة التطبيقات. الواجهة بالإنجليزية وتدعم أسماء الملفات العربية.

تظهر معاينات الصور ولقطات الفيديو في القائمة والشبكة تلقائيًا. اضغط باستمرار على **Ctrl** وحرّك عجلة الفأرة إلى الأعلى للتكبير أو الأسفل للتصغير. لإعادة الحجم الأصلي اضغط **Ctrl+0** أو انقر على النسبة المئوية أسفل النافذة.

انقر مرتين لفتح الملف. استخدم **Page Up** و**Page Down** للتنقّل، و**Space** لتشغيل الفيديو أو إيقافه مؤقتًا، و**F** لملء الشاشة، و**Esc** للعودة. تدوير الصورة يغيّر العرض فقط. لرؤية الاختصارات اضغط **F1** في مدير الملفات.

## Run or install

The release targets Linux x86-64 with AVX2. It was tested on Fedora 44 with KDE Plasma. It needs the desktop libraries above. Video requires the GStreamer [playbin](https://gstreamer.freedesktop.org/documentation/playback/playbin.html) and [gtksink](https://gstreamer.freedesktop.org/documentation/gtk/gtksink.html) plug-ins, plus decoders for your files. On Fedora the plug-ins are in `gstreamer1-plugins-base` and `gstreamer1-plugins-good-gtk`. Video thumbnails also use [gdkpixbufsink](https://gstreamer.freedesktop.org/documentation/gdkpixbuf/gdkpixbufsink.html), available in Fedora’s `gstreamer1-plugins-good`. Install the appropriate codecs for your distribution if playback fails.

Download the archive and `SHA256SUMS` from the same release. From the download directory, run

```bash
sha256sum -c SHA256SUMS
tar -xzf rattle-files-linux-x86_64.tar.gz
cd rattle-files-linux-x86_64
./RattleFiles
```

Run `./install.sh` to install for the current user. This places the executable in `~/.local/bin` and the launcher, icon and notices in your XDG data directory. It leaves the default file manager unchanged. The launcher can be pinned from the desktop application menu.

## Thumbnails and icon size

![Thumbnails for photos and videos in the file list](thumbnails.png)

Hold **Ctrl** and turn the mouse wheel up or down over your files. The footer buttons and **Ctrl +** / **Ctrl −** do the same thing. Click the percentage or press **Ctrl+0** to reset the current view. The list and grid have independent sizes in each window.

Two background workers load previews for the visible files and a small margin. Videos show a frame with a play badge without playing any audio. The app keeps up to 96 decoded originals at a maximum of 320 pixels per side in memory. It writes no thumbnail files. A file that cannot be decoded keeps its normal icon.

## Browse and organize

Pass a folder or a media file on the command line, or double-click to open it. Click column headers to sort. Ctrl and Shift select multiple items. To duplicate a file, copy and paste it into the same folder.

| Shortcut | Action |
| --- | --- |
| Alt+Left, Alt+Right, Alt+Up, Alt+Home | Back, forward, parent, home |
| Ctrl+L, Ctrl+F | Enter a path or filter names in this folder |
| Ctrl+H, Ctrl+1, Ctrl+2 | Show hidden files, list, grid |
| Ctrl+Shift+N, Ctrl+N | Create a folder or file |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select all, copy, cut, paste |
| Ctrl+Shift+C, F2, Space | Copy path, rename, properties |
| Delete | Confirm a move to the desktop Trash |
| F1, F5, Escape, Ctrl+Q | Help, refresh, clear, quit |

## Image and video viewer

![Viewing the application icon in Rattle Files](viewer.png)

The viewer follows the current folder's filter and sort order. Browsing a folder does not decode all its media. Image and video support depends on installed loaders and codecs. The viewer displays one frame of animated images, applies embedded photo orientation and scales large raster previews to at most 5120 pixels per side. SVG previews are rasterized at up to 2048 pixels. The controls never write to the original image.

| Shortcut | Action |
| --- | --- |
| Page Up / Page Down | Previous / next media file |
| Scroll, +, −, 0 | Zoom in or out, fit to window |
| Drag, R | Pan a zoomed image, rotate clockwise |
| Space, M | Play or pause video, toggle mute |
| Left / Right | Seek five seconds in video or switch images |
| F or F11, Escape | Toggle full screen, leave full screen or close |

Use the timeline and volume sliders for finer control. The folder button at the top opens the file in the system app.

## File operations

- A copy is prepared in a private directory before publication. Linux `renameat2` with `RENAME_NOREPLACE` protects moves and renames against replacing existing destinations.
- Cut and paste moves work on one filesystem within the same window. For another drive, copy, verify the result, then send the original to Trash. External clipboard file URLs are imported as copies. Progress and cancellation are available during transfers. Cancelling leaves completed items in place.
- Regular files, directories and symbolic links can be copied. Links themselves are copied. The app does not preserve every ACL, extended attribute or hard-link relationship.
- Trash recovery opens your desktop file manager. Failed Trash operations never fall back to permanent deletion.
- This is experimental software. Native GTK callbacks require Rattle's unproved FFI mode. The executable has no formal safety proof. Keep backups of important files.

## Build and test

The application lives in `src/*.rt`. Use a matching Rattle compiler and standard library from [revision 3237c1496](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56). This release used the [community compiler archive](https://github.com/suryarajendhran/rattle-builds/releases/tag/rattle-3237c1496) with extracted compiler SHA-256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`. The standard libraries were built from source.

With Bash, `cc`, GNU binutils and the runtime libraries installed, run from the project directory

```bash
export RATTLE_HOME=/path/to/anthropics-rattle/rattle
export RATTLE=/path/to/rattle-compiler
./build.sh
./test.sh
./RattleFiles ~/Downloads
```

The default build uses whole-program `-O3`. Use `OPTIMIZE=0 ./build.sh` for a baseline build. Set `BUILD_DIR` to a new directory when switching compiler revisions. The tests use a temporary home and Trash and cover Unicode, name collisions, stale selections, transfers, links, cancellation and media classification.

To exercise the GUI, run `./test-previews.sh` after building. It uses Xvfb, xdotool, FFmpeg and ImageMagick 7 to generate a WebM clip and a portrait, verify their thumbnails and check Ctrl+wheel in both views. The test only uses synthetic media and a temporary home.

See the [Rattle FFI documentation](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/compiler/backend/abi/ffi/README.md) and [third-party notices](NOTICES.txt).
