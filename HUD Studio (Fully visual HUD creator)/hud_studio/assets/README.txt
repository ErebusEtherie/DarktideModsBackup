HUD STUDIO - YOUR IMAGES AND FONTS
========================

This directory is where your own images and fonts go. HUD Studio can draw any PNG, JPEG or DDS file in
here on a Rectangle. It can use any .slug font placed inside `mod_name/assets/fonts` (including hud_studio/assets/fonts)

You need the SimpleAssets mod installed and enabled. Without it, images draw nothing, and fonts aren't available.


USING AN IMAGE
--------------

1. Drop the image into this folder (or a folder inside it).
2. In HUD Studio, select a Rectangle and set its Material to "Image".
3. Leave the first box on "hud_studio/assets/" and pick your image in the second.

A file you added while the Rectangle was selected shows up after you select it again.


FOLDER STRUCTURE
----------------

    <Darktide>\mods\hud_studio\assets\
        README.txt                 this file
        icon.png                   an image          -> picked as "icon.png"
        buttons\
            close.png              images in folders -> picked as "buttons/close.png"
        spinning-cat\
            1.png                  numbered frames   -> ONE animation in the picker
            2.png                                       ("spinning-cat/1..54.png")
            ...

- Folders inside this one are fine, as deep as you like.
- Two or more images in one folder named by a bare number (1.png, 2.png, ...) are treated as
  an animation: the picker lists them as a single entry, and picking it plays them in a loop.
- .gif files are not drawn. Split them into numbered frames first (see ANIMATIONS below).

You can also keep images here instead, and they work exactly the same:

    %APPDATA%\Fatshark\Darktide\mods\hud_studio\assets\

That folder is never touched by a mod update. If the same file is in both places, the one
under %APPDATA% is used.

Images in other mods: the first box of the Image row lists every enabled mod that has an
"assets" folder. Mod authors shipping HUD Studio blocks put their images in their own
mod's assets folder and pick that mod there.


ANIMATIONS (GIF SPLITTER)
-------------------------

Darktide cannot load .gif files, so an animation is a folder of numbered images.

The GIF splitter is an OPTIONAL download: gif-split-to-frames.txt. You MUST rename this file
to `gif-split-to-frames.ps1` - the file is shipped as a .txt to not trip up Nexus virus scans.

How to setup:

First, figure out what your Darktide directory is. This will be what <Darktide> refers to below.

Example <Darktide> path:

E:\SteamLibrary\steamapps\common\Warhammer 40,000 DARKTIDE\

After you make a note of that:

- Download `gif-split-to-frames.txt` from Nexus
- Place inside <Darktide>\mods\hud_studio\assets\
- Rename it to `gif-split-to-frames.ps1`

How to run:

- Open Powershell (Windows key + R to open the Run box, type `powershell` and hit enter)
- Type `cd "<Darktide>\mods\hud_studio\assets"` and hit enter - keep the quotes (the path has
  spaces in it), and make sure you're not typing duplicated \\ slashes
- Type `powershell -ExecutionPolicy Bypass -File .\gif-split-to-frames.ps1`

That's it! The script will then look at every .gif file inside `<Darktide>\mods\hud_studio\assets` and
create a folder named after each gif, containing split frames named 1.png, 2.png, 3.png etc.

In the game, you can then choose it as you would any other `Image`, or if using `Code` mode:

material = simple_asset_gif("gif-filename-without-extension", "png", <first frame number>, <last frame number>, <speed>)

-- example call
-- material = simple_asset_gif("spinning-cat", "png", 1, 54, 10)

Every frame is a separate image in memory. Keep animations short and small: a few dozen
frames at icon size is fine, hundreds of large frames is not. 600 frames is the limit.


FONTS
-----

Text can use your own fonts. Darktide draws text with Slug, so a font must be converted to
a .slug file first; a .ttf or .otf will not load.

1. Download the free Slug demo for Windows from https://sluglibrary.com/
2. Copy your .ttf / .otf into the demo's Fonts folder and run, from that folder:
       slugfont MyFont.ttf -o MyFont.slug
3. Put MyFont.slug in a "fonts" folder in here:  mods\hud_studio\assets\fonts\MyFont.slug
4. In HUD Studio, select a Text node, set its Font mode to "Custom" and pick the file.

Text draws in the default font until the custom one has loaded. Only the fonts folder is
read (no subfolders). Fonts are NOT backed up (see BACKUPS): keep them under
%APPDATA%\Fatshark\Darktide\mods\hud_studio\assets\fonts\ so an update cannot remove them.

IMPORTANT:
**Check a font's licence before sharing it in a mod.**


BACKUPS
-------

Updating HUD Studio may replace the whole mods\hud_studio folder, including this one. So that
your HUD does not go blank after an update, HUD Studio keeps a copy of every image you
actually use.

- When: the first time an image is drawn in a game session.
- Where:  %APPDATA%\Fatshark\Darktide\mods\hud_studio\assets_backup\
  (same file names and folders as here).
- What: only images from this folder that a Rectangle uses. Images belonging to other mods
  are not copied; reinstalling that mod brings them back.

After an update wipes this folder:

- Your HUD keeps drawing, from the backups.
- The image picker marks those images "(missing)", because they are no longer in this folder.
- To get them back properly, copy the contents of assets_backup into this folder.

Things to know:

- A backup is only used when the real file is gone. It never shows up in the picker and
  never overrides a file in this folder.
- Deleting an image here does not delete its backup. If a Rectangle still uses it, it keeps
  drawing from the backup. Delete the copy in assets_backup too if you want it gone.
- An image you edit is backed up again when its file size changes.
- An image that has never been drawn in game has no backup yet.
