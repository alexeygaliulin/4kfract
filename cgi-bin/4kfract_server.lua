#!C:/server/UniServerZ/luajit/luajit.exe
-- ============================================================
--  4kfract_server.lua  -  self-contained HTTP+CGI server and
--                         browser launcher for 4kfract_cgi.lua
--
--  Runs a minimal local HTTP server, executes 4kfract_cgi.lua
--  as a CGI child for /cgi-bin/... requests, serves static
--  files (index.html, rendered JPEGs) from the local tree, and
--  pops open your default browser at the form. No Apache, no
--  UniServer, no .htaccess needed.
--
--  USAGE
--    luajit 4kfract_server.lua [OPTIONS]
--
--  OPTIONS
--    --port N          TCP port to bind (default: 8765)
--    --host HOST       Bind address  (default: 127.0.0.1)
--    --cgi PATH        CGI script    (default: ./4kfract_cgi.lua)
--    --www DIR         Static-file   (default: .)
--    --outdir DIR      Where renderer writes JPEGs
--                      (default: ./fractals)
--    --outurl PREFIX   URL prefix mapped to --outdir
--                      (default: /fractals)
--    --luajit PATH     LuaJIT interpreter for CGI children
--                      (default: same interpreter that launched
--                      this script)
--    --renderer CMD    Full renderer command, becomes FRACT_RENDERER
--                      (default: "<luajit> ./4kfract.lua")
--    --chaos-jpeg-encoder PATH
--                      Full path to ffmpeg.exe or convert.exe for fast
--                      chaos/flame JPEG output (~10× faster than pure-Lua).
--                      Passed to the renderer via FRACT_CHAOS_JPEG_ENCODER.
--                      Example (Windows):
--                        --chaos-jpeg-encoder "C:\util\MP4Tools\bin\ffmpeg.exe"
--                      Example (Linux):
--                        --chaos-jpeg-encoder /usr/local/bin/ffmpeg
--    --no-browser      Don't auto-launch the browser
--    --verbose         Log every request
--
--  REQUIREMENTS
--    - LuaJIT (you already have it, since 4kfract.lua needs it)
--    - LuaSocket  (the only external dep). Install:
--
--      Windows LuaJIT:  download precompiled socket.dll + socket/
--                       mime.dll + mime/ from e.g.
--                         https://github.com/diegonehab/luasocket
--                       and set LUA_CPATH / LUA_PATH so LuaJIT
--                       can find them. Example:
--                         set LUA_CPATH=C:\luarocks\lib\?.dll;;
--                         set LUA_PATH=C:\luarocks\share\?.lua;;
--      Linux (Debian):  sudo apt install lua-socket
--      macOS:           brew install luarocks && luarocks install luasocket
--      Any:             luarocks install luasocket
--
--  TYPICAL SESSION
--      C:\dev\server\cgi-bin>  luajit 4kfract_server.lua ^
--          --cgi    4kfract_cgi.lua ^
--          --www    .. ^
--          --outdir ..\fractals ^
--          --verbose
--      [serving on http://127.0.0.1:8765/]
--      [opening default browser...]
--      GET  /                -> index.html
--      GET  /cgi-bin/4kfract_cgi.lua -> CGI (form)
--      POST /cgi-bin/4kfract_cgi.lua -> CGI (render)
--      GET  /fractals/...jpg -> static
-- ============================================================

local IS_WINDOWS = package.config:sub(1,1) == "\\"

-- ─────────────────────────────────────────────────────────────
-- §1  Bail out early if LuaSocket isn't installed
-- ─────────────────────────────────────────────────────────────
local ok, socket = pcall(require, "socket")
if not ok then
    io.stderr:write([[

ERROR: LuaSocket is required. Install one of these ways:

  Any platform with LuaRocks:
      luarocks install luasocket

  Windows LuaJIT (no LuaRocks):
      1. Grab precompiled socket.dll + mime.dll + socket/ + mime/
         modules from a LuaSocket binary distribution.
      2. Put them somewhere, e.g. C:\luasocket\.
      3. Before running this script:
           set LUA_CPATH=C:\luasocket\?.dll;;
           set LUA_PATH=C:\luasocket\?.lua;C:\luasocket\?\init.lua;;

  Debian/Ubuntu:
      sudo apt install lua-socket

Detail: ]] .. tostring(socket) .. "\n\n")
    os.exit(1)
end

local ffi = require("ffi")

-- ─────────────────────────────────────────────────────────────
-- §2  Config + CLI arg parsing
-- ─────────────────────────────────────────────────────────────
local CFG = {
    HOST              = "127.0.0.1",
    PORT              = 8765,
    CGI_SCRIPT        = "./4kfract_cgi.lua",
    WWW_DIR           = ".",
    OUT_DIR           = "./fractals",
    OUT_URL           = "/fractals",
    LUAJIT            = arg[-1] or "luajit",  -- arg[-1] = interpreter path
    RENDERER          = nil,                  -- if nil, derived later
    CHAOS_JPEG_ENCODER= nil,                  -- full path to ffmpeg/convert for fast JPEG
    NO_BROWSER        = false,
    VERBOSE           = false,
}

local i = 1
while i <= #arg do
    local a = arg[i]
    if     a == "--port"       then i=i+1; CFG.PORT       = tonumber(arg[i]) or error("--port needs N")
    elseif a == "--host"       then i=i+1; CFG.HOST       = arg[i] or error("--host needs VALUE")
    elseif a == "--cgi"        then i=i+1; CFG.CGI_SCRIPT = arg[i] or error("--cgi needs PATH")
    elseif a == "--www"        then i=i+1; CFG.WWW_DIR    = arg[i] or error("--www needs DIR")
    elseif a == "--outdir"     then i=i+1; CFG.OUT_DIR    = arg[i] or error("--outdir needs DIR")
    elseif a == "--outurl"     then i=i+1; CFG.OUT_URL    = arg[i] or error("--outurl needs PREFIX")
    elseif a == "--luajit"     then i=i+1; CFG.LUAJIT     = arg[i] or error("--luajit needs PATH")
    elseif a == "--renderer"   then i=i+1; CFG.RENDERER   = arg[i] or error("--renderer needs CMD")
    elseif a == "--chaos-jpeg-encoder" then
        i=i+1; CFG.CHAOS_JPEG_ENCODER = arg[i] or error("--chaos-jpeg-encoder needs PATH")
    elseif a == "--no-browser" then CFG.NO_BROWSER = true
    elseif a == "--verbose"    then CFG.VERBOSE    = true
    elseif a == "--help" or a == "-h" then
        -- reprint the header comment
        local f = io.open(arg[0], "r")
        if f then
            for line in f:lines() do
                if line:find("^%-%-") then
                    io.write(line:gsub("^%-%-%s?", ""), "\n")
                elseif #line > 0 and not line:find("^%-") then
                    break
                end
            end
            f:close()
        end
        os.exit(0)
    else
        io.stderr:write("unknown option: "..tostring(a).."\n")
        os.exit(2)
    end
    i = i + 1
end

-- CGI script fallback: if neither .lua nor .ljbc exists, we warn;
-- if only .ljbc exists, update CFG.CGI_SCRIPT to point to it so the
-- spawn command is correct.
do
    local function file_exists(p)
        local f = io.open(p, "rb")
        if f then f:close(); return true end
        return false
    end
    local cgi = CFG.CGI_SCRIPT
    if not file_exists(cgi) then
        -- Try replacing .lua extension with .ljbc, and then -- u373 --
        -- NEXT TO THIS SERVER SCRIPT.  In a user installation every Lua
        -- file lives in cgi-bin/ while the web root (index.html,
        -- fractals/, flames/) is its parent, so the server is started from
        -- the parent as `luajit cgi-bin/4kfract_server.lua'.  The
        -- cwd-relative default then misses by exactly one directory, and
        -- arg[0] is the only thing that knows where the scripts are.
        --
        -- Order matters: a .ljbc in the CURRENT directory still wins over
        -- a .lua next to the script, because that is what an installation
        -- that ships bytecode beside the server has always meant.
        -- u1064 (P-14883): `{ cgi:gsub(...) }' puts BOTH of gsub's
        -- return values in the table -- the string AND the replacement
        -- count -- so cands[2] was the number 0 or 1.  file_exists then
        -- ran on a number.  The extra parentheses truncate gsub to one
        -- value, which is what every other call in this file does.
        local cands = { (cgi:gsub("%.lua$", ".ljbc")) }
        local selfdir = (arg[0] or ""):match("^(.*[/\\])")
        if selfdir then
            local base = cgi:match("([^/\\]+)$") or cgi
            cands[#cands + 1] = selfdir .. base
            cands[#cands + 1] = selfdir .. base:gsub("%.lua$", ".ljbc")
        end
        local found
        for _, c in ipairs(cands) do
            if c ~= cgi and file_exists(c) then found = c; break end
        end
        if found then
            io.stderr:write(string.format(
                "[server] %s not found; using %s\n", cgi, found))
            CFG.CGI_SCRIPT = found
        else
            io.stderr:write(string.format(
                "[server] WARNING: CGI script not found: %s\n", cgi))
        end
    end
end

-- Derive a renderer command if the user didn't provide one.
-- Fallback chain: 4kfract.lua -> 4kfract.ljbc (precompiled binary)
if not CFG.RENDERER then
    local function file_exists(p)
        local f = io.open(p, "rb")
        if f then f:close(); return true end
        return false
    end
    -- u373: the same one-directory miss as the CGI above.  Candidates in
    -- order: the current directory (.lua then .ljbc -- unchanged), then
    -- next to this server script, which is where a cgi-bin installation
    -- keeps every Lua file.  A path with a space in it is quoted; one
    -- without is not, so the common case produces the SAME string this
    -- code has always produced.
    local function rcmd(p)
        if p:find(" ", 1, true) then p = '"' .. p .. '"' end
        return string.format('%s %s', CFG.LUAJIT, p)
    end
    local cands = { "./4kfract.lua", "./4kfract.ljbc" }
    local selfdir = (arg[0] or ""):match("^(.*[/\\])")
    if selfdir then
        cands[#cands + 1] = selfdir .. "4kfract.lua"
        cands[#cands + 1] = selfdir .. "4kfract.ljbc"
    end
    local pick
    for _, c in ipairs(cands) do
        if file_exists(c) then pick = c; break end
    end
    if pick then
        CFG.RENDERER = rcmd(pick)
        if pick ~= "./4kfract.lua" then
            -- Say which one, and why: a .ljbc runs directly (modules
            -- qjulia.ljbc etc. are found via the package.path that
            -- 4kfract.lua/ljbc extends at startup to include ./?.ljbc),
            -- and a path outside the current directory is the cgi-bin
            -- layout being picked up rather than a missing file.
            io.stderr:write("[server] renderer: " .. pick ..
                            " (./4kfract.lua is not in the current directory)\n")
        end
    else
        -- Nothing anywhere; keep the .lua path so the error message from
        -- the renderer is informative (file not found).
        CFG.RENDERER = rcmd("./4kfract.lua")
        io.stderr:write("[server] WARNING: 4kfract.lua not found in the current"
                        .. " directory or beside 4kfract_server.lua\n")
    end
end

-- Normalise: ensure OUT_URL begins with "/" and has no trailing "/"
if CFG.OUT_URL:sub(1,1) ~= "/" then CFG.OUT_URL = "/" .. CFG.OUT_URL end
CFG.OUT_URL = CFG.OUT_URL:gsub("/+$", "")

-- ─────────────────────────────────────────────────────────────
-- §3  FFI: set env vars in this process so children inherit
-- ─────────────────────────────────────────────────────────────
local set_env
if IS_WINDOWS then
    -- __stdcall is REQUIRED on 32-bit LuaJIT; on 64-bit it's a no-op.
    -- Load from kernel32.dll explicitly to avoid symbol-resolution
    -- flakiness on ffi.C.
    -- u1064 (P-14884): cl.lua:628 declares the SAME symbol as
    --   void SetEnvironmentVariableA(char *, char *);
    -- and a second ffi.cdef of a name already declared differently is a
    -- hard error that kills whichever module loads second -- the u996
    -- class.  Both now go through one declaration, here, and cl.lua
    -- requires it instead of writing its own.  pcall because another
    -- module in the same process may legitimately have declared it
    -- IDENTICALLY first, which is not an error worth dying over.
    pcall(ffi.cdef, [[
    int __stdcall SetEnvironmentVariableA(const char* name, const char* value);
    ]])
    local kernel32 = ffi.load("kernel32")
    set_env = function(k, v)
        kernel32.SetEnvironmentVariableA(k, v or "")
    end
else
    ffi.cdef[[ int setenv(const char* name, const char* value, int overwrite);
               int unsetenv(const char* name); ]]
    set_env = function(k, v)
        if v == nil then ffi.C.unsetenv(k)
        else ffi.C.setenv(k, v, 1) end
    end
end

-- ─────────────────────────────────────────────────────────────
-- §4  Tiny helpers
-- ─────────────────────────────────────────────────────────────
local function log(...)
    if CFG.VERBOSE then
        io.stderr:write(os.date("[%H:%M:%S] "), table.concat({...}, " "), "\n")
    end
end

local function log_always(...)
    io.stderr:write(os.date("[%H:%M:%S] "), table.concat({...}, " "), "\n")
end

local function url_decode(s)
    -- For QUERY STRINGS: '+' means a space (application/x-www-form-urlencoded).
    if not s then return "" end
    s = s:gsub("+", " ")
    s = s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
    return s
end

local function url_decode_path(s)
    -- For URL PATHS: '+' is a LITERAL plus (only %XX is decoded).  Using the
    -- query-string decoder here turned '+' in a filename (e.g. a Julia c value
    -- "c-0.788+0.000i") into a space, so the static image couldn't be found.
    if not s then return "" end
    return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

local MIME = {
    html = "text/html; charset=utf-8",
    htm  = "text/html; charset=utf-8",
    css  = "text/css",
    js   = "application/javascript",
    json = "application/json",
    jpg  = "image/jpeg",
    jpeg = "image/jpeg",
    png  = "image/png",
    gif  = "image/gif",
    bmp  = "image/bmp",
    svg  = "image/svg+xml",
    txt  = "text/plain; charset=utf-8",
    log  = "text/plain; charset=utf-8",
    ico  = "image/x-icon",
    ply  = "application/octet-stream",
    obj  = "text/plain; charset=utf-8",
    stl  = "application/octet-stream",
    csv  = "text/csv; charset=utf-8",
    vtk  = "text/plain; charset=utf-8",
}
local function mime_for(path)
    local ext = path:match("%.([^%.]+)$")
    return ext and MIME[ext:lower()] or "application/octet-stream"
end

-- Normalise a filesystem path, resolve "..", and guard against
-- path traversal. Returns nil if the path escapes the root.
--
-- u1064 (P-14882) -- THE BUG THIS NOW REFUSES.  url_decode_path runs
-- BEFORE this function (the path is decoded at request-parse time), and
-- it decodes every %XX, `%5c' among them.  The old loop split only on
-- `/', so a decoded backslash was an ORDINARY CHARACTER inside a
-- segment: `..\..\..\Windows' was one segment, matched neither ".."
-- nor ".", and was appended whole.  Demonstrated on her own tree with
-- both functions lifted verbatim and IS_WINDOWS true:
--
--   /../../../Windows/win.ini           -> nil            (refused, correct)
--   /..%2f..%2f..%2fWindows%2fwin.ini   -> nil            (refused, correct)
--   /..%5c..%5c..%5cWindows%5cwin.ini   -> WWW_DIR\..\..\..\Windows\win.ini
--   /a/..%5c..%5c..%5cUsers             -> WWW_DIR\a\..\..\..\Users
--
-- Three changes, each the answer to one way in:
--
--  1. BOTH separators split, on every platform.  Not `IS_WINDOWS and
--     also backslash': the server has to be safe wherever it runs, and
--     the pattern must not depend on the platform it is read on.  The
--     cost is named rather than hidden -- a POSIX file whose NAME
--     contains a literal backslash is no longer servable.  Nothing
--     generates such a name here (the gallery builds names from the
--     formula or flame name, outname.lua strips the rest), and no file
--     in her tree has one.
--  2. A `..' segment at depth 0 is refused, as before, and a final
--     sweep asserts no `..' survived -- so a future change to the
--     splitting cannot quietly reopen this.
--  3. A segment that is a DRIVE LETTER (`C:') or an empty one from a
--     UNC-style `\\server' prefix is refused rather than joined under
--     the root, and so is a NUL byte, which would truncate the path at
--     the C boundary and leave a different file open than the one
--     checked.
local function safe_join(root, rel)
    if type(rel) ~= "string" then return nil end
    if rel:find("%z") then return nil end        -- a NUL truncates at the C call
    rel = rel:gsub("^[/\\]+", "")
    local parts = {}
    for seg in rel:gmatch("[^/\\]+") do
        if seg == ".." then
            if #parts == 0 then return nil end
            parts[#parts] = nil
        elseif seg == "." then                   -- drop
        elseif seg:match("^%a:$") then
            return nil                           -- a drive letter is not a name
        else
            parts[#parts+1] = seg
        end
    end
    -- belt and braces: nothing above may have let one through
    for i = 1, #parts do
        if parts[i] == ".." then return nil end
    end
    local sep = IS_WINDOWS and "\\" or "/"
    if #parts == 0 then return root end
    return root .. sep .. table.concat(parts, sep)
end

-- ─────────────────────────────────────────────────────────────
-- §5  HTTP request parsing + response sending
-- ─────────────────────────────────────────────────────────────
local function parse_request(client)
    client:settimeout(30)
    local line, err = client:receive("*l")
    if not line then return nil, "no request line: "..tostring(err) end
    log("raw request line:", line)
    local method, raw_path = line:match("^(%S+)%s+(%S+)%s+HTTP/")
    if not method then return nil, "bad request line: "..line end

    -- split path and query string
    local path, query = raw_path:match("^([^%?]+)%??(.*)$")

    -- headers
    local headers = {}
    while true do
        local h = client:receive("*l")
        if not h or h == "" then break end
        local k, v = h:match("^([^:]+):%s*(.*)$")
        if k then headers[k:lower()] = v end
    end

    -- body for POST
    local body = ""
    if method == "POST" then
        local len = tonumber(headers["content-length"] or "0") or 0
        if len > 0 then
            body = client:receive(len) or ""
        end
    end

    return {
        method  = method,
        path    = url_decode_path(path),
        raw_path = raw_path,
        query   = query or "",
        headers = headers,
        body    = body,
    }
end

local STATUS_TEXT = {
    [200] = "OK",            [204] = "No Content",
    [301] = "Moved Permanently", [302] = "Found",
    [304] = "Not Modified",  [400] = "Bad Request",
    [403] = "Forbidden",     [404] = "Not Found",
    [405] = "Method Not Allowed",
    [500] = "Internal Server Error",
}

local function send_response(client, status, headers, body)
    body = body or ""
    headers = headers or {}
    local txt = STATUS_TEXT[status] or ""
    local lines = { string.format("HTTP/1.0 %d %s", status, txt) }

    -- Normalise the incoming headers table to a case-insensitive
    -- view so we don't accidentally emit two headers with the same
    -- semantic name (e.g. "Content-Length" from us and
    -- "content-length" from a CGI). Chromium rejects that with
    -- ERR_RESPONSE_HEADERS_MULTIPLE_CONTENT_LENGTH; Firefox parses
    -- it but goes into a quirk mode that silently drops <form>
    -- elements.  Use the canonical capitalisation as the key.
    local function canon(name)
        -- Title-case each dash-separated part: "content-length" -> "Content-Length"
        return (name:lower():gsub("(%a)(%w*)", function(a, b)
            return a:upper()..b
        end))
    end
    local merged = {}
    for k, v in pairs(headers) do merged[canon(k)] = v end

    -- Strip any hop-by-hop / server-owned headers the CGI may have
    -- set.  The server is authoritative for these.
    merged["Content-Length"]    = nil
    merged["Connection"]        = nil
    merged["Server"]            = nil
    merged["Transfer-Encoding"] = nil

    -- Required / server-owned headers
    if not merged["Content-Type"] then
        merged["Content-Type"] = "text/plain; charset=utf-8"
    end
    merged["Content-Length"] = tostring(#body)
    merged["Connection"]     = "close"
    merged["Server"]         = "4kfract_server/1.0"

    for k, v in pairs(merged) do
        lines[#lines+1] = k..": "..v
    end
    lines[#lines+1] = ""
    lines[#lines+1] = ""
    local header_block = table.concat(lines, "\r\n")
    client:send(header_block)
    if #body > 0 then client:send(body) end

    -- DEBUG: dump exactly what we sent as headers, so we can check
    -- there's no duplicate Content-Length / Connection / etc.
    if CFG.VERBOSE then
        log("HTTP headers sent:\n"..header_block)
    end
    -- expose merged back to the debug block below
    headers = merged

    -- DEBUG: dump the exact body that went over the wire, so we can
    -- compare against last_cgi_raw.txt and prove whether the server
    -- is mangling anything between reading the CGI output and
    -- transmitting it. Only for HTML responses, only when --verbose.
    if CFG.VERBOSE and status == 200
       and headers["Content-Type"] and headers["Content-Type"]:find("html") then
        local dbg_path = CFG.OUT_DIR ..
            (IS_WINDOWS and "\\" or "/") .. "last_http_body.txt"
        local fd = io.open(dbg_path, "wb")
        if fd then
            fd:write(body)
            fd:close()
            log("HTTP body dumped to:", dbg_path,
                "(", #body, "bytes )",
                "view at", CFG.OUT_URL.."/last_http_body.txt")
        end
    end
end

-- ─────────────────────────────────────────────────────────────
-- §6  Static file serving
-- ─────────────────────────────────────────────────────────────
local function serve_file(client, fs_path)
    local f = io.open(fs_path, "rb")
    if not f then
        send_response(client, 404, {["Content-Type"]="text/plain"},
                      "404 Not Found: "..fs_path)
        return
    end
    local data = f:read("*a")
    f:close()
    send_response(client, 200,
        { ["Content-Type"] = mime_for(fs_path),
          ["Cache-Control"] = "no-cache" }, data)
end

local function serve_static(client, url_path, root)
    -- "/" → index.html
    if url_path == "/" then url_path = "/index.html" end
    local fs = safe_join(root, url_path)
    if not fs then
        send_response(client, 403, nil, "403 Forbidden")
        return
    end
    serve_file(client, fs)
end

-- ─────────────────────────────────────────────────────────────
-- §7  CGI execution
-- ─────────────────────────────────────────────────────────────
local function temp_path(suffix)
    local dir
    if IS_WINDOWS then
        dir = os.getenv("TEMP") or os.getenv("TMP") or "."
    else
        dir = "/tmp"
    end
    local name = string.format("4kfract_%d_%d%s",
        os.time(), math.random(100000, 999999), suffix or "")
    local sep = IS_WINDOWS and "\\" or "/"
    return dir..sep..name
end

-- Quote a single arg for the host shell.
--
-- u1064 (P-14885): this was one of TEN copies, in three incompatible
-- Windows dialects, and not one of the ten refused a CR or an LF.  The
-- body now lives in shquote.lua; see its header for what each copy got
-- wrong.  It returns nil and a reason for a value that cannot be put on
-- a command line at all.  Every value this server quotes is a
-- CONFIGURED path (CFG.LUAJIT, the CGI script, a temp file, OUT_DIR,
-- the browser URL) rather than anything a request carries, so the
-- never-nil contract its callers rely on is kept -- but a refusal is
-- SAID OUT LOUD, and the token returned cannot name any file, so a
-- command is never built from a value this process could not quote.
-- u1064 (P-14909): this script is run BY FULL PATH from the server's
-- working directory, which is the web root ABOVE cgi-bin/ -- so
-- `require' must be told where this script's own modules are before the
-- first one is asked for.  (4kfract_cgi.lua has carried the same three
-- lines before require("example") since the formula dropdown silently
-- fell back to its short inline list for the same reason.)
do
    local selfdir = (arg and arg[0] or ""):match("^(.*)[/\\]")
    if selfdir and #selfdir > 0 then
        package.path = selfdir .. "/?.lua;" .. package.path
    end
end
local SHQ = require("shquote")
local function shquote(s)
    local q, why = SHQ.arg(s, IS_WINDOWS)
    if q == nil then
        log_always("[server] refusing to quote a value: " .. tostring(why))
        return IS_WINDOWS and '"\0"' or "'\0'"
    end
    return q
end

-- u212: which script a .lua URL runs.  The configured one, unless the
-- URL names a SIBLING `<name>_cgi.lua' that exists next to it -- then
-- that one (so flamehunt_cgi.lua runs on the same server as the form,
-- /cgi-bin/flamehunt_cgi.lua on port 8765).  Only the `_cgi.lua' suffix
-- and only the configured script's own folder: a URL cannot name an
-- arbitrary Lua file to execute.
local function cgi_script_for(path)
    local base = path:match("([%w%-]+_cgi%.lua)$")
    if not base then return CFG.CGI_SCRIPT end
    local dir = CFG.CGI_SCRIPT:match("^(.*[/\\])") or ""
    local cand = dir .. base
    if cand ~= CFG.CGI_SCRIPT then
        local f = io.open(cand, "rb")
        if f then f:close(); return cand end
    end
    return CFG.CGI_SCRIPT
end

local function run_cgi(client, req)
    local script = cgi_script_for(req.path)
    -- Populate the CGI environment. These variables are read by
    -- 4kfract_cgi.lua via os.getenv() in the child process.
    set_env("GATEWAY_INTERFACE", "CGI/1.1")
    set_env("SERVER_PROTOCOL",   "HTTP/1.0")
    set_env("SERVER_SOFTWARE",   "4kfract_server/1.0")
    set_env("SERVER_NAME",       CFG.HOST)
    set_env("SERVER_PORT",       tostring(CFG.PORT))
    -- u263 / P-607: this used to be the literal "127.0.0.1" for every
    -- request, whoever connected.  4kfract_cgi.lua now decides from
    -- REMOTE_ADDR whether it may offer a native preview window (which
    -- blocks the renderer until a human closes it), so a constant here
    -- would have told the CGI that a browser on another machine was
    -- local -- the gate would have been decorative.  LuaSocket gives us
    -- the real peer; the literal stays only as the fallback for a socket
    -- that cannot answer, which is the conservative direction only
    -- because this server is meant to be bound to loopback.  If you bind
    -- it to a LAN address, the peer address is now what decides.
    local _peer = "127.0.0.1"
    do
        local okP, ip = pcall(function() return (client:getpeername()) end)
        if okP and type(ip) == "string" and ip ~= "" then _peer = ip end
    end
    set_env("REMOTE_ADDR",       _peer)
    set_env("SCRIPT_NAME",       req.path)
    set_env("SCRIPT_FILENAME",   script)
    set_env("REQUEST_URI",       req.raw_path)
    set_env("REQUEST_METHOD",    req.method)
    set_env("QUERY_STRING",      req.query or "")
    set_env("CONTENT_TYPE",      req.headers["content-type"] or "")
    set_env("CONTENT_LENGTH",    tostring(#req.body))
    set_env("HTTP_HOST",         req.headers["host"] or CFG.HOST)
    set_env("HTTP_USER_AGENT",   req.headers["user-agent"] or "")
    set_env("HTTP_ACCEPT",       req.headers["accept"] or "")
    set_env("HTTP_COOKIE",       req.headers["cookie"] or "")
    -- The three vars the CGI script itself reads
    set_env("FRACT_RENDERER",    CFG.RENDERER)
    set_env("FRACT_OUTDIR",      CFG.OUT_DIR)
    set_env("FRACT_OUTURL",      CFG.OUT_URL)
    -- Optional: path to ffmpeg/convert for fast chaos JPEG output.
    -- The CGI injects --chaos-jpeg-encoder into every render command when set.
    if CFG.CHAOS_JPEG_ENCODER and CFG.CHAOS_JPEG_ENCODER ~= "" then
        set_env("FRACT_CHAOS_JPEG_ENCODER", CFG.CHAOS_JPEG_ENCODER)
    else
        set_env("FRACT_CHAOS_JPEG_ENCODER", nil)   -- clear in case it was set previously
    end
    -- Forward --verbose to the CGI so it appends a request log to
    -- %TEMP%\4kfract_cgi.log; handy when Render "doesn't do anything".
    if CFG.VERBOSE then set_env("FRACT_DEBUG", "1") end

    -- Write POST body to a temp file so we can pipe it into the
    -- CGI child's stdin (os.execute / io.popen don't let us do
    -- both stdin + stdout capture simultaneously, so we use a
    -- pair of temp files).
    local in_path  = temp_path(".in")
    local out_path = temp_path(".out")
    local fi = io.open(in_path, "wb")
    if fi then fi:write(req.body); fi:close() end

    -- Build the shell command. On Windows, os.execute() runs
    -- `cmd.exe /c <cmd>`; when <cmd> contains multiple quoted
    -- paths plus redirection (< > 2>&1) cmd.exe's quote-stripping
    -- rule misparses it with "The filename, directory name, or
    -- volume label syntax is incorrect." The fix is to wrap the
    -- ENTIRE command in one extra outer pair of quotes so cmd
    -- peels them off first and only then interprets the rest.
    local cmd = string.format('%s %s < %s > %s 2>&1',
        shquote(CFG.LUAJIT), shquote(script),
        shquote(in_path),   shquote(out_path))
    if IS_WINDOWS then
        cmd = '"' .. cmd .. '"'
    end

    log("CGI body bytes:", #req.body,
        "CONTENT_LENGTH=", tostring(#req.body))
    if #req.body > 0 then
        log("CGI body head:", req.body:sub(1, 200))
    end
    log("CGI cmd:", cmd)

    local rc = os.execute(cmd)
    log("CGI rc:", tostring(rc))
    os.remove(in_path)

    local fo = io.open(out_path, "rb")
    local raw = fo and fo:read("*a") or ""
    if fo then fo:close() end
    os.remove(out_path)

    log("CGI output bytes:", #raw)
    if #raw > 0 then
        log("CGI output head:", raw:sub(1, 200):gsub("[\r\n]+", " | "))
    end

    -- DEBUG: dump the raw CGI output to a file so we can inspect
    -- the exact HTML the browser is receiving. Only active when
    -- --verbose is set.  The file is placed in OUT_DIR so it's
    -- reachable via the same /fractals/ URL prefix.
    if CFG.VERBOSE then
        local dbg_path = CFG.OUT_DIR .. (IS_WINDOWS and "\\" or "/") .. "last_cgi_raw.txt"
        local fd = io.open(dbg_path, "wb")
        if fd then
            fd:write(raw)
            fd:close()
            log("CGI raw dumped to:", dbg_path,
                "view at", CFG.OUT_URL.."/last_cgi_raw.txt")
        end
    end

    if #raw == 0 then
        send_response(client, 500, { ["Content-Type"] = "text/plain" },
            "CGI produced no output.\ncmd: "..cmd.."\nrc: "..tostring(rc))
        return
    end

    -- Split CGI headers (terminated by blank line) from body.
    -- We also normalise malformed line endings that Windows CGIs
    -- commonly emit. If the CGI script wrote "\r\n" explicitly while
    -- its stdout was still in text mode, the CRT translates every
    -- \n into \r\n, producing "\r\r\n" line endings and
    -- "\r\r\n\r\r\n" header/body separators. That token matches
    -- neither "\r\n\r\n" nor "\n\n", so without this normalisation
    -- the splitter falls through to some stray blank line deep
    -- inside the HTML, and most of the document ends up re-emitted
    -- as HTTP headers.
    do
        -- collapse \r\r\n (and any longer run of \r before \n) to \r\n
        local cleaned = raw:gsub("\r+\n", "\r\n")
        if cleaned ~= raw then
            log("CGI output had \\r\\r\\n line endings; normalised.",
                "original:", #raw, "bytes  cleaned:", #cleaned, "bytes")
            raw = cleaned
        end
    end

    local hdr_end, body_start
    local p = raw:find("\r\n\r\n", 1, true)
    if p then hdr_end, body_start = p - 1, p + 4
    else
        p = raw:find("\n\n", 1, true)
        if p then hdr_end, body_start = p - 1, p + 2
        else hdr_end, body_start = 0, 1
        end
    end

    local hdrs_raw = raw:sub(1, hdr_end)
    local body     = raw:sub(body_start)
    log("CGI split: headers =", #hdrs_raw, "bytes, body =", #body, "bytes")

    local headers = {}
    local status  = 200
    for line in hdrs_raw:gmatch("[^\r\n]+") do
        local k, v = line:match("^([^:]+):%s*(.*)$")
        if k then
            if k:lower() == "status" then
                status = tonumber(v:match("^(%d+)")) or 200
            elseif k:lower() == "location" then
                headers["Location"] = v
                if status == 200 then status = 302 end
            else
                headers[k] = v
            end
        end
    end

    send_response(client, status, headers, body)
end

-- ─────────────────────────────────────────────────────────────
-- §8  Routing
-- ─────────────────────────────────────────────────────────────
local function is_cgi_path(path)
    -- Any .lua under the server tree is treated as a CGI script
    -- target, but we only ever RUN CFG.CGI_SCRIPT; we map the
    -- URL /cgi-bin/4kfract_cgi.lua (and any other .lua URL) to it.
    return path:match("%.lua$") ~= nil
end

local function handle(client)
    local req, err = parse_request(client)
    if not req then
        -- Browsers like to open "speculative" keep-alive sockets
        -- and drop them without sending any request; that's what
        -- a "closed" error here means. Nothing to respond to, so
        -- just quietly drop the connection.
        if err and err:find("closed") then
            log("(idle connection closed by client, ignoring)")
            return
        end
        log("bad request:", err or "?")
        pcall(send_response, client, 400, nil, "Bad request")
        return
    end
    log(req.method, req.path)

    -- Serve rendered fractals by URL prefix
    if req.path:sub(1, #CFG.OUT_URL + 1) == CFG.OUT_URL.."/" then
        local rel = req.path:sub(#CFG.OUT_URL + 2)
        local fs = safe_join(CFG.OUT_DIR, rel)
        if fs then serve_file(client, fs)
        else send_response(client, 403, nil, "403 Forbidden") end
        return
    end

    -- Any .lua URL → run the configured CGI script
    if is_cgi_path(req.path) then
        run_cgi(client, req)
        return
    end

    -- Otherwise static file from WWW_DIR
    serve_static(client, req.path, CFG.WWW_DIR)
end

-- ─────────────────────────────────────────────────────────────
-- §9  Browser launcher
-- ─────────────────────────────────────────────────────────────
local function launch_browser(url)
    if IS_WINDOWS then
        -- "start" is a cmd.exe builtin, needs an empty title arg.
        os.execute('start "" ' .. shquote(url))
    else
        -- Best-effort: try xdg-open, then macOS open.
        os.execute('(xdg-open '..shquote(url)..
                   ' || open '..shquote(url)..
                   ') >/dev/null 2>&1 &')
    end
end

-- ─────────────────────────────────────────────────────────────
-- §10  Main loop
-- ─────────────────────────────────────────────────────────────
math.randomseed(os.time())

-- Sanity check: CGI script exists
do
    local f = io.open(CFG.CGI_SCRIPT, "rb")
    if not f then
        io.stderr:write("ERROR: CGI script not found: "..CFG.CGI_SCRIPT.."\n")
        io.stderr:write("       pass --cgi PATH to override.\n")
        os.exit(1)
    end
    f:close()
end

-- Make sure the output dir exists
if IS_WINDOWS then
    local win = CFG.OUT_DIR:gsub("/", "\\")
    os.execute(string.format('if not exist %s md %s', shquote(win), shquote(win)))
else
    os.execute('mkdir -p '..shquote(CFG.OUT_DIR))
end

local server, serr = socket.bind(CFG.HOST, CFG.PORT)
if not server then
    io.stderr:write("ERROR: couldn't bind "..CFG.HOST..":"..CFG.PORT..": "..
        tostring(serr).."\n")
    io.stderr:write("       (pass --port N to pick a different port)\n")
    os.exit(1)
end
server:settimeout(1)  -- so Ctrl-C is responsive

local url = string.format("http://%s:%d/", CFG.HOST, CFG.PORT)
log_always("serving 4kfract_cgi.lua on", url)
log_always("CGI:",       CFG.CGI_SCRIPT)
log_always("www root:",  CFG.WWW_DIR)
log_always("out dir:",   CFG.OUT_DIR, "mapped to", CFG.OUT_URL)
log_always("renderer:",  CFG.RENDERER)
if CFG.CHAOS_JPEG_ENCODER and CFG.CHAOS_JPEG_ENCODER ~= "" then
    log_always("chaos JPEG encoder:", CFG.CHAOS_JPEG_ENCODER)
else
    log_always("chaos JPEG encoder: auto-detect from PATH (or set --chaos-jpeg-encoder)")
end
log_always("press Ctrl-C to stop.")

if not CFG.NO_BROWSER then
    log_always("launching default browser...")
    launch_browser(url)
end

while true do
    local client, aerr = server:accept()
    if client then
        local ok, ehandle = pcall(handle, client)
        if not ok then
            log_always("handler error:", tostring(ehandle))
            pcall(send_response, client, 500,
                { ["Content-Type"] = "text/plain" },
                "Internal server error: "..tostring(ehandle))
        end
        client:close()
    elseif aerr ~= "timeout" then
        log_always("accept error:", tostring(aerr))
    end
end