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
- `/dlsave` (or `/debuglogkeeper`), or the **Save** button left of Close in _DebugLog's window,
  reloads the interface, which is how to get the log onto disk without logging out.
- With WoWUnit installed, its test results go to _DebugLog too, in a "WoWUnit" tab with columns
  Result, Addon and Message: a line each time a test's status changes, a failure in red with its
  error. The Result dropdown picks Passed, Mixed or Failed; the search box finds an addon. Saved as
  e.g. `Failed~Lightsworn~tooltip: …/Tests.lua:12: Expected 3 Got 2`.

Needs _DebugLog. Made for WoW: Forever.

## Where it ends up

`WTF\Account\<ACCOUNT>\SavedVariables\DebugLogKeeper.lua`, written by the game at logout or reload:

```lua
DebugLogKeeperDB = {
    ["sessions"] = {
        {
            ["from"] = "2026-12-15 19:02:11",
            ["to"] = "2026-12-15 19:40:45",
            ["character"] = "Trudy Ps",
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

`character` is the name as the client shows it: on Forever with the character's surname and without
a realm ("Trudy Ps"), elsewhere "Name-Realm". A long tab starts with a line `(n older lines dropped)`. A session in which nothing was logged is
not saved.

## Development

How it works: _DebugLog keeps its log in its AceAddon object (`debuglog`, tab name → entries
`{ t = time, m = text }`), which this addon reads through `LibStub("AceAddon-3.0"):GetAddon("_DebugLog")`
on `PLAYER_LOGOUT`. Nothing in _DebugLog is changed or hooked.

The Save button is the magic button of _DebugLog's frame widget, which _DebugLog leaves unused:
its window reads `debugLog_defaultMagicButtonText`, `…StatusText` and `…CB` from its GUI module when
it is created, and `SaveButton.lua` sets those (unless another addon already set the callback).

WoWUnit runs each test group five times after its event and calls `WoWUnit:UpdateStatus()` after
every round. `WoWUnitLog.lua` hooks that call with `hooksecurefunc`, walks `WoWUnit.children`
(groups, then tests) and logs a test only when `test:Status()` differs from what it logged last
(1 Idle, skipped; 2 Passed; 3 Mixed; 4 Failed, with `test.errors[1]`). Before the tab's first line
it registers a format of its own (`DLAPI.RegisterFormat`, `DLAPI.SetFormat`), whose `GetSTData`
splits `Result~Addon~text` into columns: _DebugLog's default format has one narrow category column
only, which an addon name does not fit.

Tests: `lua tests/check.lua` runs StyLua, WoW Lua LS and the busted specs with a 100% coverage
check; `tests/setup-lua.ps1` sets up Lua 5.1 and the rocks in `.lua\`.

Renaming: every name the game sees comes from the folder name. By hand: the folder, the `.toc`
(its name and `## SavedVariables`), the rockspec and `tests/helper.lua`'s `.toc` name.

## License

MIT
