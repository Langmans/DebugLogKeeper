# DebugLog Keeper

_DebugLog shows what addons log, but keeps it in
memory only: a `/reload` or logout and it is gone. DebugLog Keeper writes each session's log to its
saved variables as plain text, so it can be read outside the game, by you or by a tool.

> [!NOTE]
> **Inspiration:** _DebugLog by Expelliarm5s. I wanted its log kept after a reload, so Claude can
> read what my addons logged while I played.

- At every logout or `/reload` the session's lines go in, per _DebugLog tab, with their time.
- The newest 2000 lines per tab, and the last 5 sessions, newest first.
- Colours, icons and link codes are stripped; a link keeps its text.
- `/dlsave` (or `/debuglogkeeper`) reloads the interface, which is how to get the log onto disk
  without logging out.

Needs _DebugLog. Made for WoW: Forever.

## Where it ends up

`WTF\Account\<ACCOUNT>\SavedVariables\DebugLogKeeper.lua`, written by the game at logout or reload:

```lua
DebugLogKeeperDB = {
    ["sessions"] = {
        {
            ["from"] = "2026-12-15 19:02:11",
            ["to"] = "2026-12-15 19:40:45",
            ["character"] = "Trudy-Ps",
            ["tabs"] = {
                ["GatherMate2_MapFilter"] = {
                    "19:02:13 start~map button",
                    "19:05:40 map~icons hidden",
                },
            },
        },
    },
}
```

A long tab starts with a line `(n older lines dropped)`. A session in which nothing was logged is
not saved.

## Development

How it works: _DebugLog keeps its log in its AceAddon object (`debuglog`, tab name → entries
`{ t = time, m = text }`), which this addon reads through `LibStub("AceAddon-3.0"):GetAddon("_DebugLog")`
on `PLAYER_LOGOUT`. Nothing in _DebugLog is changed or hooked.

Tests: `lua tests/check.lua` runs StyLua, WoW Lua LS and the busted specs with a 100% coverage
check; `tests/setup-lua.ps1` sets up Lua 5.1 and the rocks in `.lua\`.

Renaming: every name the game sees comes from the folder name. By hand: the folder, the `.toc`
(its name and `## SavedVariables`), the rockspec and `tests/helper.lua`'s `.toc` name.

## License

MIT
