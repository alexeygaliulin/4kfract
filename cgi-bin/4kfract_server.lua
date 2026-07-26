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
        -- Try replacing .lua extension with .ljbc
        local cgi_ljbc = cgi:gsub("%.lua$", ".ljbc")
        if cgi_ljbc ~= cgi and file_exists(cgi_ljbc) then
            io.stderr:write(string.format(
                "[server] %s not found; using precompiled %s\n", cgi, cgi_ljbc))
            CFG.CGI_SCRIPT = cgi_ljbc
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
    if file_exists("./4kfract.lua") then
        CFG.RENDERER = string.format('%s ./4kfract.lua', CFG.LUAJIT)
    elseif file_exists("./4kfract.ljbc") then
        -- Precompiled LuaJIT bytecode: run directly.  Modules (qjulia.ljbc etc.)
        -- are found via package.path which 4kfract.lua/ljbc extends at startup
        -- to include ./?.ljbc alongside the usual ./?.lua entries.
        CFG.RENDERER = string.format('%s ./4kfract.ljbc', CFG.LUAJIT)
        io.stderr:write("[server] 4kfract.lua not found; using precompiled 4kfract.ljbc\n")
    else
        -- Neither source nor binary present; keep the .lua path so the error
        -- message from the renderer is informative (file not found).
        CFG.RENDERER = string.format('%s ./4kfract.lua', CFG.LUAJIT)
        io.stderr:write("[server] WARNING: 4kfract.lua not found in current directory\n")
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
    ffi.cdef[[
    int __stdcall SetEnvironmentVariableA(const char* name, const char* value);
    ]]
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
local function safe_join(root, rel)
    -- Strip leading "/"; split on "/"
    rel = rel:gsub("^/+", "")
    local parts = {}
    for seg in rel:gmatch("[^/]+") do
        if seg == ".." then
            if #parts == 0 then return nil end
            parts[#parts] = nil
        elseif seg ~= "." then
            parts[#parts+1] = seg
        end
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
local function shquote(s)
    if s == nil then return IS_WINDOWS and '""' or "''" end
    s = tostring(s)
    if IS_WINDOWS then
        s = s:gsub('(\\*)"', function(bs) return bs..bs..'\\"' end)
        s = s:gsub('(\\+)$',  function(bs) return bs..bs end)
        s = s:gsub("%%", "%%%%")
        return '"' .. s .. '"'
    else
        return "'" .. s:gsub("'", [['\'']]) .. "'"
    end
end

local function run_cgi(client, req)
    -- Populate the CGI environment. These variables are read by
    -- 4kfract_cgi.lua via os.getenv() in the child process.
    set_env("GATEWAY_INTERFACE", "CGI/1.1")
    set_env("SERVER_PROTOCOL",   "HTTP/1.0")
    set_env("SERVER_SOFTWARE",   "4kfract_server/1.0")
    set_env("SERVER_NAME",       CFG.HOST)
    set_env("SERVER_PORT",       tostring(CFG.PORT))
    set_env("REMOTE_ADDR",       "127.0.0.1")
    set_env("SCRIPT_NAME",       req.path)
    set_env("SCRIPT_FILENAME",   CFG.CGI_SCRIPT)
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
        shquote(CFG.LUAJIT), shquote(CFG.CGI_SCRIPT),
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