# scottypub.lrplugin

A personal Lightroom Classic plugin for organizing photos and publishing them to SmugMug.

## Commands

All of these are in Lightroom under **File > Plug-in Extras**.

| Command | File | What it does |
| --- | --- | --- |
| Setup SmugMug Collections | `SetupSmugmugCollections.lua` | Creates a published smart collection for each month, grouped by year. Photos are left out if they are rejected, have a color label, or have a `PRIVATE` or `PROFESSIONALS` keyword. |
| Detect Duplicates | `DetectDuplicates.lua` | Finds photos taken at the same moment, adds them to a new collection in the "Duplicates" set, and color labels the copies. The labels are explained at the top of the file. |
| Report Photo Meta | `ReportPhotoMetadata.lua` | Shows the dates, names and folder of the selected photo. |

**Detect Duplicates replaces existing color labels** on the duplicates it finds, including clearing the label of the copy it keeps. Back up your catalog before running it.

The two commands work together: the SmugMug collections skip photos with a color label, so labeled duplicates are not published.

## Install

1. Clone this repository. Keep the folder name ending in `.lrplugin`.
2. In Lightroom, open **File > Plug-in Manager**, click **Add**, and choose the folder.

After changing the code, reload the plugin in the Plug-in Manager.

## What the code expects in your catalog

| Needed | Used by |
| --- | --- |
| A folder named `Originals` | Detect Duplicates |
| Filename presets named `ISO8601` and `ScottyG` | Detect Duplicates, Report Photo Meta |
| A SmugMug publish service named `scottgorlin`, with a collection set named `Archive` | Setup SmugMug Collections |

The folder, service and set names are constants at the top of each file.

## Code layout

- `Info.lua` tells Lightroom the plugin's name and menu items.
- Each command has its own file, which Lightroom runs when you choose the menu item.
- `Utils.lua` holds helpers shared by the commands. It never calls Lightroom, so it can be run and tested without it.

Lightroom uses Lua 5.1. Its API is documented in the Lightroom Classic SDK, which Adobe provides as a separate download.
