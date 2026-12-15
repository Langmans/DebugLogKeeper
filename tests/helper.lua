-- Loaded once by busted before the spec files (see .busted). Reads the .toc the way the client
-- does and defines NewClient (tests/wow.lua). busted runs from the repository root, so paths are
-- relative to it.

local sh = require("tests.sh")

TOC_TEXT = sh.read("DebugLogKeeper.toc")

-- The load order: every file the .toc names.
TOC_FILES = {}
for line in TOC_TEXT:gmatch("[^\r\n]+") do
    line = line:match("^%s*(.-)%s*$")
    if line ~= "" and not line:match("^#") then TOC_FILES[#TOC_FILES + 1] = line:gsub("\\", "/") end
end

-- The "## Key: value" lines.
TOC_METADATA = {}
for key, value in TOC_TEXT:gmatch("## ([^:\r\n]+):%s*([^\r\n]-)%s*\r?\n") do
    TOC_METADATA[key] = value
end

dofile("tests/wow.lua")
