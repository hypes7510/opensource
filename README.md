# VIIIPlay: open source parts

VIIIPlay is a free fan mod for the Zombies mode of Call of Duty: Black Ops III. This repository holds a selection of the mod's own scripts and menus from the released version, so other modders can read them.

**You need your own copy of Black Ops III.** No game files are included: no models, textures, sounds, films, maps or game scripts.

**This is not the whole mod.** It can't be installed or built from here. To play VIIIPlay, use its Steam Workshop page.

## What is here

| Folder | Contents |
|---|---|
| `mod/scripts` | Our scripts that run during a match (GSC and CSC) |
| `mod/ui`, `mod/lua` | Menus and on-screen display (Lua) |
| `tools` | Two small Python tools for menu files |

Comments were removed. Some scripts call files that are not in this repository.

## Tools

They need Python 3 and work on Lua files that are mostly large tables. The game's Lua compiler can crash on those when they hold too many fixed values.

- `lua_const_scan.py` only reads. It gives a rough warning for the files you name: `python tools/lua_const_scan.py --mod-dir <mod folder> --files <file>`.
- `lua_chunk_wrap.py` splits such tables and **can overwrite files**. Make a backup first.

## Credits

VIIIPlay also uses work by other makers. Their files are not in this repository, and nothing here gives you rights to them. The makers are named on the credits page inside the mod.

## Legal

VIIIPlay is not made, approved or supported by Activision or Treyarch. Call of Duty and Black Ops are trademarks of Activision. Names of weapons, maps and characters belong to their owners.

No licence has been chosen yet. Until there is one, all rights are reserved.
