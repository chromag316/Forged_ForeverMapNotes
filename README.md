# Forever Map Notes

`Forever Map Notes` is a standalone map notes addon for World of Warcraft Forever.

It adds manual map notes, edit/delete dialogs, and automatic node notes for mining, herbalism, and treasure chests, plus vendors that sell recipes.

## Install

Copy the `Forged_ForeverMapNotes` folder into the Forever client's `Interface\AddOns` folder
and enable it on the character select screen.

## Usage

- **Ctrl+Right-click** the world map: add a note.
- **Right-click** a note: edit or delete it.
- Note button in the map's bottom-left corner: choose which categories show on the world map.
- Settings page under **Esc > Options > AddOns** (or `/fmn settings`): turn minimap
  notes and auto-logging on or off, and choose which types show on the minimap
  and which types are logged automatically.
- Notes on your current map are also shown on the minimap (toggle on the settings page).
  They appear there as small dots: mining gold like the mining tracking dots, and the others in class colors:
  herbs hunter green, treasure warrior tan, recipe vendors mage blue and notes priest white.
- Mining, herb and treasure gathers are logged automatically. Only world
  treasure chests count as treasure (Battered, Solid and Large chests,
  footlockers, Buccaneer's Strongbox and the Outland fel iron and adamantite
  chests); quest containers and other objects you open aren't logged.
- Vendors that sell recipes are logged when you open their window. The note's
  tooltip lists every recipe seen there. Recipe vendor notes are saved per
  character; all other notes are shared across the account.
- The map filter and the settings page are saved per character. A character's
  first login with this version keeps the settings it had before.
- The addon ships with known mining and herb nodes (`Data/KnownNodes.lua`).
  They're added to your notes once; deleting one keeps it deleted.

Slash commands: `/fmn add <text>`, `/fmn show|hide <notes|mining|herb|treasure|recipes>`,
`/fmn auto on|off`, `/fmn settings`, `/fmn debug`, `/fmn count`.

## Screenshot

![Notes, mining and herb nodes on the Dun Morogh map, with a note's tooltip](screenshots/screenshot-1.jpg)

## Sharing gathering nodes

Players send their account's SavedVariables file:

    WTF\Account\<ACCOUNT>\SavedVariables\Forged_ForeverMapNotes.lua

Merge one or more of those files into the shipped data, then release a new
addon version:

    python tools/merge_known_nodes.py <file> [<file> ...]

Only mining and herb notes are taken. Nodes already known (same name within
0.5% of the map) are skipped, and new ones are added as a new batch that each
account imports once. `--dry-run` reports counts without writing.

## Releasing

1. Bump `## Version:` in `Forged_ForeverMapNotes.toc`, then commit and push to `main`.
2. Build the zip from the committed files. It holds a `Forged_ForeverMapNotes/`
   folder that players extract into `Interface\AddOns`; `tools/` is not tracked,
   and `.gitignore` and `screenshots/` are left out:

       git archive --format=zip --prefix=Forged_ForeverMapNotes/ -o Forged_ForeverMapNotes-<version>.zip HEAD -- . ':!.gitignore' ':!screenshots'

3. Create the GitHub release, which also creates the `v<version>` tag on the
   current `main` commit:

       gh release create v<version> Forged_ForeverMapNotes-<version>.zip --target main --title "Forever Map Notes <version>" --notes "<what changed>"

4. Delete the local zip.

## Known issues

- Gathering detection matches English spell names in `Gathering.lua`, so gathers
  aren't logged on clients in other languages. If a gather isn't logged, run
  `/fmn debug`, gather once, and add the printed spell name.
- Treasure chests are matched by their exact English names in `TREASURE_NAMES`
  in `Gathering.lua`. If a treasure chest isn't logged, run `/fmn debug`, open
  it, and add the printed name in lowercase.

## License

[MIT](LICENSE), © 2026 Chromag316.
