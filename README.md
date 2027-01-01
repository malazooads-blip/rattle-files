# Rattle Files

A native Linux file manager with a built-in photo and video viewer. The application is written in [Rattle](https://github.com/anthropics/rattle) and uses GTK 3, GIO, GdkPixbuf, Cairo and GStreamer through its C interface.

[Download for Linux x86-64](https://github.com/malazooads-blip/rattle-files/releases/latest) · [Viewer source](src/media.rt) · [SVG icon](rattle-files.svg)

![Rattle Files browsing a demo folder](preview.png)

## التشغيل

مدير ملفات لنظام لينكس يفتح الصور والفيديو داخل التطبيق. نزّل حزمة لينكس من [صفحة الإصدارات](https://github.com/malazooads-blip/rattle-files/releases/latest)، وفكّ الضغط ثم شغّل `RattleFiles` مباشرة، أو شغّل `./install.sh` لإضافته إلى قائمة التطبيقات. الواجهة بالإنجليزية وتدعم أسماء الملفات العربية.

تظهر معاينات الصور ولقطات الفيديو في القائمة والشبكة تلقائيًا. اضغط باستمرار على **Ctrl** وحرّك عجلة الفأرة إلى الأعلى للتكبير أو الأسفل للتصغير. لإعادة الحجم الأصلي اضغط **Ctrl+0** أو انقر على النسبة المئوية أسفل النافذة.

انقر مرتين لفتح الملف. استخدم **Page Up** و**Page Down** للتنقّل، و**Space** لتشغيل الفيديو أو إيقافه مؤقتًا، و**F** لملء الشاشة، و**Esc** للعودة. تدوير الصورة يغيّر العرض فقط. لرؤية الاختصارات اضغط **F1** في مدير الملفات.

اسحب الملفات إلى مجلد أو إلى سطح المكتب أو إلى منطقة رفع الملفات في المتصفح. اضغط **Ctrl** أثناء السحب للنسخ. افتح **Network** للوصول إلى المجلدات المشتركة. تعرض **Trash** فقط ما حذفته من Rattle Files منذ الإصدار 1.2، ويمكن استعادته بزر **Restore**.

افتح تبويبًا جديدًا عبر **Ctrl+T**، واقسم النافذة إلى لوحتين عبر **F3**. اضغط **Ctrl+Z** للتراجع عن النقل أو النسخ أو إعادة التسمية أو الحذف إلى السلة. حدّد عدة عناصر واضغط **F2** لإعادة تسميتها معًا بعد مراجعة الأسماء الجديدة. من قائمة الزر الأيمن يمكنك ضغط الملفات أو فتحها بتطبيق آخر أو فتح الطرفية في المجلد.

استخدم **Ctrl+L** ثم ابدأ كتابة المسار لرؤية الاقتراحات، و**Tab** للإكمال. يبحث **Ctrl+F** في أسماء الملفات والمجلدات، بما فيها المخفية والمتجاهلة داخل المجلدات الفرعية. اضغط **Ctrl+Shift+F** لتبديل نطاق البحث. ثبّت الملفات والمجلدات عبر **Ctrl+D** واضغط بزر الفأرة الأيمن على الاختصار لترتيبه أو إزالته. افتح **Appearance** من الشريط العلوي لتخصيص الألوان وكثافة العرض. اضغط بزر الفأرة الأيمن على ملف AppImage أو RPM لإظهار الخيارات المتاحة.

انقر بزر الفأرة الأيمن على الجهاز ضمن **Removable Devices** لتغيير اسم القسم أو تهيئته أو فصله أو عرض خصائصه. يفتح **Manage partitions** القرص في مدير الأقسام. **التهيئة تمسح بيانات القسم المحدد** وتتطلب كتابة معرّفه للتأكيد.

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

Archives need libarchive 3 (`libarchive.so.13`), which the application links directly. `/usr/bin/7z` is optional. It creates and opens encrypted 7z files and extracts other 7z files faster. PDF pages in the Details sidebar need `/usr/bin/pdftoppm` and `/usr/bin/pdfinfo` from Poppler.

Network connections use the desktop GIO backends. GVfs FUSE makes a connected share available as a regular folder. AppImage extraction uses `/usr/bin/unsquashfs` from squashfs-tools. The RPM action needs `/usr/bin/pkcon` and a working PackageKit service. All three features are optional.

## Drag and drop

Drag a selection from the list or grid. A border highlights the destination and the footer shows the action. Drop onto a folder, the parent arrow, an address breadcrumb or a sidebar place. The edges of the view scroll during a drag. After a drop, a small menu asks whether to **move** or **copy**. Hold **Ctrl** to copy or **Shift** to move without being asked, or press **Esc** to cancel. Holding a drag over a folder, place or tab for five seconds opens it, so files can be dropped deeper inside. Files that were cut are drawn lighter until they are pasted. Sidebar entries of mounted removable devices accept files too. The context menu of a selection also offers **Move to** and **Copy to** each connected drive. Rattle Files never requests that a different source application delete the originals.

A move to another drive removes an original only after the drive has confirmed the copy. Many small items share one confirmation, which is several times faster than asking for each of them. If such a move is interrupted, some items may be in both places, but none is lost. Drives with NTFS through FUSE and network shares confirm each file on its own.

The desktop or destination application controls drops outside Rattle Files. Drag files onto a supporting browser upload area to attach them. The application uses [GTK drag and drop](https://docs.gtk.org/gtk3/signal.Widget.drag-data-received.html) and local file URLs.

## Search, appearance and activity

Select files or folders and press **Ctrl+D** or choose **Pin to Places**. With no selection this pins the current folder. Right-click a shortcut to reorder or remove it without touching the original. The main menu can restore default places while keeping custom items. The ordered list lives in `$XDG_CONFIG_HOME/rattle-files/places`.

Press **Ctrl+L** and type a path. Matching folders appear as you type. **Tab** completes a name. **Enter** opens a folder or reveals and selects the file at the entered path. Both absolute paths and `~/` work. Press **Ctrl+F** to search names recursively, including dotfiles and ignored folders. The Rattle worker matches a case-insensitive literal substring without invoking fd or reading ignore rules. **Ctrl+Shift+F** toggles background search in subfolders. The worker skips symbolic links to directories and has no result limit. **Ctrl+Alt+F** opens the filters for names, wildcards, regular expressions, contents, type, size and date. Filters can be saved under a name. Folders that could not be read are listed after the search. The list shows the containing folder for nested results. **Ctrl+Enter** reveals the selected file in its folder.

The insights bar summarizes visible files or the selection. Directory contents are excluded from the byte total. Use **Largest file** to select the largest regular file. Copies show progress and throughput, with an estimated time remaining when the total size is known. Transfers wait in a queue. The running one stays on one line, and the **waiting** button beside it opens a short list where each waiting transfer can be put first, paused or cancelled. A paused one lets the others go ahead, and a name that already exists asks whether to skip, keep both, merge or replace. The history button shows up to 12 recent operations for the current window, kept in memory.

Open **Appearance** from the toolbar to select a light, dark or system theme, five accents, three spacing levels, the startup view, thumbnails, the sidebar and the insights bar. Preferences stay in `$XDG_CONFIG_HOME/rattle-files/appearance.conf` (normally `~/.config/rattle-files/appearance.conf`).

## Network, private Trash and packages

- **Recent** lists the last 200 files and folders that you moved or copied, newest first, with the folder where each one is now. The context menu can show an item in its folder, or clear the list without touching the files. Items on a drive that is not connected return with the drive. The list stays on this computer.
- **Network** lists mounted SMB, NFS, SSHFS, WebDAV and other supported shares. Choose **Connect to server** or enter an address such as `smb://server/share`, `sftp://user@server` or `davs://server/folder` in the location bar. The [desktop mount operation](https://docs.gtk.org/gio/method.File.mount_enclosing_volume.html) handles authentication. Omit passwords from addresses. If GIO cannot provide a local path, browse folders and copy regular files to a local folder. This fallback does not edit the remote server.
- **Trash** is separate from the desktop Trash. It stores items and original paths in `$XDG_DATA_HOME/rattle-files/Trash` (normally `~/.local/share/rattle-files/Trash`). Restore refuses to overwrite existing files. If a parent folder is missing, recreate it before restoring. **Delete forever** and **Empty Trash** require confirmation. Files on other filesystems remain in place when they cannot be moved into the private Trash. Earlier desktop Trash items remain available through your system file manager.
- **AppImage** actions work with [type 2 images](https://docs.appimage.org/reference/architecture.html). Right-click and choose **Extract AppImage here** to create a sibling `.AppDir` without running the image. **Install AppImage for me** creates an executable copy under the user's data directory in `rattle-files/AppImages` and a menu launcher in `applications`. Neither action launches the program.
- **Install RPM via PackageKit** requests a system installation with [pkcon install-local](https://manpages.debian.org/testing/packagekit-tools/pkcon.1.en.html). The system may require authorization. Only install software from sources you trust.

## Thumbnails and icon size

![Thumbnails for photos and videos in the file list](thumbnails.png)

Hold **Ctrl** and turn the mouse wheel up or down over your files. The footer buttons and **Ctrl +** / **Ctrl −** do the same thing. Click the percentage or press **Ctrl+0** to reset the current view. The list and grid have independent sizes in each window.

Two background workers load previews for the visible files and a small margin. Videos show a frame with a play badge without playing any audio. The app keeps up to 96 decoded originals at a maximum of 320 pixels per side in memory. It writes no thumbnail files. A file that cannot be decoded keeps its normal icon.

## Tabs, panes and undo

**Ctrl+T** opens a tab, **Ctrl+W** closes it and **Ctrl+Shift+T** brings it back. **F3** shows two folders side by side, and **Shift+F6** or **Shift+F7** moves or copies the selection to the other pane. Drag tabs to reorder them. Each tab shows the sign of its place, so a removable drive, Downloads and Home are easy to tell apart. Tabs return the next time the application starts. The list columns can be resized, reordered and hidden.

**Ctrl+Z** reverses copies, moves, renames, new items and moves to the private Trash, and **Ctrl+Shift+Z** repeats them. An undo stops with an explanation if a file changed in the meantime. Permanent deletion cannot be undone. Undo history is kept until the window closes.

## Rename many items

Select several items and press **F2**. The dialog replaces literal text or a regular expression, adds text before or after the name, numbers items, changes letter case and handles extensions. The added text can hold `{n}`, `{date}`, `{time}`, `{year}`, `{month}` and `{day}`, taken from the modification time. The list shows each old and new name with any problem, and nothing is renamed until all names are valid. Swapped names and cycles work. If one rename fails, all names return to what they were. An interrupted rename is put back at the next start.

## Browse and organize

Pass a folder or a media file on the command line, or double-click to open it. Lists start with the newest items first, folders before files. Click column headers to sort; the chosen column and direction are remembered. Folders show the total size of the files inside them, counted by one low priority background thread that does not follow links or enter mounted file systems. Ctrl and Shift select multiple items. To duplicate a file, copy and paste it into the same folder.

| Shortcut | Action |
| --- | --- |
| Alt+Left, Alt+Right, Alt+Up, Alt+Home | Back, forward, parent, home |
| Ctrl+L, Tab | Enter a path and complete a folder name |
| Ctrl+F, Ctrl+Shift+F | Search all names or toggle subfolders |
| Ctrl+Enter | Reveal a result in its containing folder |
| F6, F7 | Move or copy to a folder using a destination picker |
| Ctrl+comma, F9 | Appearance, toggle sidebar |
| Ctrl+H, Ctrl+1, Ctrl+2 | Show hidden files, list, grid |
| Ctrl+Shift+N, Ctrl+N | Create a folder or file |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select all, copy, cut, paste |
| Ctrl+Shift+C, F2, Space | Copy path, rename one or many, properties |
| Ctrl+Z, Ctrl+Shift+Z | Undo, redo |
| Ctrl+T, Ctrl+W, Ctrl+Tab | New tab, close tab, next tab |
| F3, Shift+F3, Shift+F6, Shift+F7 | Split view, switch pane, move or copy to the other pane |
| Ctrl+Alt+F | Search filters |
| Shift+F4 | Open a terminal in the folder or the selected folders |
| Delete | Confirm a move to the private Trash, or permanent deletion inside it |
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

## File properties

Modification and deletion times use the local time zone and the format `YYYY/MM/DD hh:mm AM/PM`, for example `2026/03/07 03:31 PM`. Sorting uses the original timestamps.

The information button in the toolbar toggles the Details sidebar. It previews images, a frame of a video, PDF pages and the beginning of text files. Text is shown as is and never run. For photos with EXIF metadata, Exiv2 supplies camera and capture information.

Select a file and press **Space** to see its size, modification time, permissions, numeric owner and group, and MIME type inferred from the name. Optional media metadata uses `/usr/bin/ffprobe` and PDF metadata uses `/usr/bin/pdfinfo`. The available fields depend on the format and the metadata stored in the file. **Copy details** copies the displayed fields.

For folders and selections of several items, Properties counts files, folders, bytes and disk use in the background. Hard links count once and symbolic links are not followed. **Permissions** changes only the boxes you touch, shows the result in symbolic and octal form, and enters folders only when you ask. **Disks and partitions** in the main menu lists internal and removable volumes with their state and free space. Internal volumes are shown for information only.

## Other applications

**Open with** in the context menu lists the applications registered for the file type. The default changes only when you tick **Always use this application**. **Open terminal here** starts the terminal chosen in the desktop settings, or Konsole. Both need a local folder.

## Archives, media conversion and removable devices

- Right-click a ZIP and choose **Extract ZIP to folder** to put its contents into a new sibling folder named after the archive. **Extract ZIP and move archive to Trash** sends the archive to Rattle Files Trash only after extraction succeeds. If the private Trash is on a different filesystem, the archive stays in place. ZIP, 7z, TAR, ISO, CPIO and compressed files open in the same way. RAR files open through libarchive, which does not support every variant. **Browse and extract** shows the contents and extracts a selection. **Compress** creates ZIP, 7z and TAR archives with three levels and optional passwords for ZIP and 7z. The entries of a ZIP are unpacked on several processor cores at once, and 7z files use the 7z tool when it is installed. Entries that point outside the target folder, unsafe links and archives that expand suspiciously are refused. Passwords are never placed in program arguments. Creating RAR files is not supported, and encrypted RAR files cannot be opened.
- Right-click a local image, video or audio file and choose **Convert format**. Video profiles include MP4 with H.264, HEVC or AV1, MKV with H.264, and WebM with VP9. Images support JPEG, PNG and WebP. Audio supports MP3, AAC in M4A, WAV, FLAC and Opus. Conversion uses `/usr/bin/ffmpeg` and its available encoders. It writes beside the original. Video uses the first video and audio tracks, and image conversion writes the first frame.
- **Removable devices** lists connected storage volumes reported by the desktop. Click a mounted device to open it. Click an unmounted volume to ask the desktop to mount it and then open its folder. Right-click it to open it in a new tab or window.

Right-click a removable volume to **Rename volume**, **Format volume**, **Unmount**, **Safely remove drive** or view **Device properties**. These operations use UDisks2 and the desktop authorization prompt. Rename and format unmount the selected volume first. Click it again to remount. Unmount other volumes on the same drive before safe removal.

**Formatting erases the selected volume.** Check the device path, label and size before typing the exact path to enable **Erase and format**. The menu offers the available exFAT, FAT, NTFS, ext4 and Btrfs tools. **Manage partitions** opens the parent disk in KDE Partition Manager or GNOME Disks for creating, resizing and deleting partitions. Review the target in that editor before applying changes.

## File operations

- Copies are prepared under a private name before publication. Linux `renameat2` with `RENAME_NOREPLACE` protects moves and renames against replacing existing destinations.
- Moving to another drive copies and checks each item before removing its original. Cut works within the same window. External clipboard file URLs are imported as copies. Progress and cancellation are available during transfers. Cancelling leaves completed items in place.
- Regular files, directories and symbolic links can be copied. Links themselves are copied. The app does not preserve every ACL, extended attribute or hard-link relationship.
- Local copies try filesystem cloning, then bounded kernel transfers and buffered I/O. Failed Trash operations leave originals in place.
- This is experimental software. Native GTK callbacks require Rattle's unproved FFI mode. The executable has no formal safety proof. Keep backups of important files.

## Software

**Software** in the sidebar installs, updates and removes applications from four sources. Each needs its own tool and is simply reported as missing without it.

| Source | Search | Install, update, remove | Download |
| --- | --- | --- | --- |
| Flathub | the local AppStream catalog | `flatpak`, per user | |
| RPM | the Fedora catalog, then `dnf5` | PackageKit (`pkcon`) | `dnf5 download` |
| AppImage | the AppImageHub list, or a pasted GitHub project address | `curl`, into the user's data folder | the file, to Downloads |
| Snap | the Snap store | `snap` | `snap download` |

**Discover** lists the catalogs by category, **Installed** and **Updates** list what is on the computer. A row opens its description. Removing an RPM first lists the installed packages that depend on it, and protected system packages are refused. There is no whole system update.

**Tasks** lists what is running, waiting, paused and finished. Each source runs its own task, so a slow RPM download does not hold Flathub or AppImage. RPM updates still go one at a time because PackageKit holds one lock. A waiting task can be run first or removed, and a finished failure can be tried again. A Flathub or RPM download that makes no progress for four minutes is stopped and put at the back of the queue, and after three times it is paused. Nothing is interrupted while packages are being written.

A running task shows its percentage, speed and time left as far as its tool reports them: Flatpak writes them out, PackageKit and snapd publish them, and for AppImages the program measures them. `dnf5 download` and `snap download` show only that they are working.

- **Pause** stops a task and **Resume** continues it. An AppImage continues from the last byte, and Flatpak reuses what it already fetched until the computer restarts. A paused snap change is aborted and starts again. An RPM can be paused only while PackageKit says it can stop, not while packages are being written.
- A lost connection is tried again up to three times, after 5, 15 and 45 seconds, and waits while there is no network.
- Unfinished tasks are written to disk. After a crash or a power cut they are offered again and run only when you choose **Resume**. A power cut while RPM is writing packages can still leave the package database needing repair, which this program does not do.

**What's new** shows the release notes of an update: the Flathub catalog, the repository advisory for an RPM, or the GitHub release for an AppImage. Snap publishes none, and neither do some third party RPM repositories.

An AppImage is downloaded over HTTPS and checked against the SHA-256 that GitHub publishes. When none is published the result says it was not verified. It runs with your own permissions, so install only from projects you trust. Nothing is checked or downloaded until the page is first opened.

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

Run `./test-devices.sh` to check the removable device menu, UDisks calls and safety checks on a synthetic disk. This test uses Bubblewrap, a private D-Bus service, Python with PyGObject, GIO development headers, Xvfb and xdotool.

Each further script covers one area: `test-loading.sh`, `test-tabs.sh`, `test-transfer.sh`, `test-undo.sh`, `test-preview-pane.sh`, `test-archives.sh`, `test-archive-ui.sh`, `test-search.sh`, `test-search-ui.sh`, `test-rename.sh`, `test-properties.sh`, `test-software.sh`, `test-software-tasks.sh`, `test-software-queue.sh`, `test-windows.sh`, `test-drop.sh`, `test-queue.sh`, `test-recent.sh` and `test-integration.sh`. `ENTRY=check_software ./build.sh` checks the catalog readers and download safety rules. The Software tests use stand-in package tools, so nothing is installed or downloaded. `test-latency.sh` measures how fast large folders appear. They use temporary homes, private X servers and test programs only.

Run `./test-places.sh` to check pinning, reordering, removal and hidden results. Run `./test-desktop.sh` to exercise drag and drop, private Trash, a simulated mounted share, path completion and search in a temporary Xvfb session. Run `./benchmark.sh` to time nested name search and the copy and rename of a 128 MiB synthetic file. The benchmark compares the copies and cleans up its temporary folder. Set `TMPDIR` to test a particular filesystem.

See the [Rattle FFI documentation](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/compiler/backend/abi/ffi/README.md) and [third-party notices](NOTICES.txt).
