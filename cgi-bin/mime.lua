-- ============================================================
--  mime.lua  -  Minimal stand-in for LuaSocket's mime module.
--
--  4kfract_server.lua does NOT require this file, but LuaSocket
--  ships socket + mime together, so this exists as a companion
--  for any code that does `require("mime")`.
--
--  Implements:
--      mime.b64  (plain or streaming) -> base64
--      mime.unb64 (plain or streaming) -> bytes
--      mime.stuff(a, b) -> a..b   (simple CRLF join fallback)
-- ============================================================
local M = { _VERSION = "ffimime 0.1" }

-- Base64 alphabet
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function to_b64(data)
    if data == nil or data == "" then return "" end
    local out = {}
    local len = #data
    local i = 1
    while i <= len do
        local b1, b2, b3 = data:byte(i, i+2)
        b2 = b2 or 0
        b3 = b3 or 0
        local n = b1 * 65536 + b2 * 256 + b3
        local c1 = math.floor(n / 262144) % 64 + 1
        local c2 = math.floor(n / 4096)   % 64 + 1
        local c3 = math.floor(n / 64)     % 64 + 1
        local c4 = n % 64 + 1
        out[#out+1] = B64:sub(c1,c1) .. B64:sub(c2,c2)
        if i + 1 > len then out[#out+1] = "==" break end
        out[#out+1] = B64:sub(c3,c3)
        if i + 2 > len then out[#out+1] = "="  break end
        out[#out+1] = B64:sub(c4,c4)
        i = i + 3
    end
    return table.concat(out)
end

-- build lookup table for decode
local B64_REV = {}
for i = 1, #B64 do B64_REV[B64:sub(i,i)] = i - 1 end
B64_REV["="] = 0

local function from_b64(data)
    if data == nil or data == "" then return "" end
    -- strip whitespace
    data = data:gsub("%s+", "")
    local pad = 0
    if data:sub(-2) == "==" then pad = 2
    elseif data:sub(-1) == "=" then pad = 1
    end
    local out = {}
    for i = 1, #data, 4 do
        local a = B64_REV[data:sub(i,   i)] or 0
        local b = B64_REV[data:sub(i+1, i+1)] or 0
        local c = B64_REV[data:sub(i+2, i+2)] or 0
        local d = B64_REV[data:sub(i+3, i+3)] or 0
        local n = a*262144 + b*4096 + c*64 + d
        out[#out+1] = string.char(
            math.floor(n/65536) % 256,
            math.floor(n/256)   % 256,
            n % 256)
    end
    local s = table.concat(out)
    if pad > 0 then s = s:sub(1, #s - pad) end
    return s
end

-- LuaSocket's mime.b64 supports two forms: mime.b64(data) and
-- the filter-style mime.b64(chunk, prev) used with ltn12. We
-- support both trivially by ignoring the second arg.
function M.b64(a, b)   return to_b64(a or b) end
function M.unb64(a, b) return from_b64(a or b) end
function M.stuff(a, b) return (a or "")..(b or "") end

return M