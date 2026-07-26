-- ============================================================
--  socket.lua  -  LuaJIT FFI-based minimal LuaSocket replacement
--
--  Implements just enough of LuaSocket's public API to run
--  4kfract_server.lua:
--      socket.bind(host, port[, backlog])  -> server-sock
--      sock:accept()                        -> client-sock, nil/"timeout"
--      sock:settimeout(seconds)             -> 1
--      sock:send(data)                      -> bytes-sent / nil,err,sent
--      sock:receive(pattern)                -> line / bytes / "*a" / nil,err
--          patterns: "*l", "l", N (bytes), "*a", "a"
--      sock:close()                         -> nil
--
--  Works on Windows (Winsock2, ws2_32.dll) and POSIX (libc's
--  BSD socket + poll). x86 and x64 LuaJIT both fine.
--
--  Place next to 4kfract_server.lua, OR set LUA_PATH so
--  require("socket") finds this file.
--
--  NOT a full LuaSocket. No UDP, no DNS, no HTTP, no SMTP, no
--  IPv6, no non-blocking connect, no Unix sockets. Intended
--  only as a self-contained drop-in for a local CGI server.
-- ============================================================
local ffi = require("ffi")

local IS_WINDOWS = package.config:sub(1,1) == "\\"

-- Shared C structs (same layout on both platforms). Avoid the
-- "struct sockaddr" name since LuaJIT sometimes parses it
-- differently across platform headers; use our own typedefs.
ffi.cdef[[
typedef struct _sock_in_addr {
    uint32_t s_addr;
} _sock_in_addr;

typedef struct _sock_addr_in {
    uint16_t sin_family;
    uint16_t sin_port;
    _sock_in_addr sin_addr;
    char sin_zero[8];
} _sock_addr_in;

typedef struct _sock_addr_raw {
    uint16_t sa_family;
    char sa_data[14];
} _sock_addr_raw;

typedef struct _sock_timeval {
    long tv_sec;
    long tv_usec;
} _sock_timeval;
]]

-- Platform-specific socket API
local sock          -- FFI library handle for socket calls
local close_fn      -- close/closesocket
local errno_info    -- () -> (message, errno)
local poll_fn       -- (pollfd[], timeout_ms) -> int

if IS_WINDOWS then
    ffi.cdef[[
    typedef uintptr_t _sock_fd;

    typedef struct _WSAData {
        uint16_t wVersion;
        uint16_t wHighVersion;
        char szDescription[257];
        char szSystemStatus[129];
        unsigned short iMaxSockets;
        unsigned short iMaxUdpDg;
        char* lpVendorInfo;
    } _WSAData;

    int      __stdcall WSAStartup(uint16_t wVersionRequested, _WSAData* lpWSAData);
    int      __stdcall WSACleanup(void);
    int      __stdcall WSAGetLastError(void);

    _sock_fd __stdcall socket(int af, int type, int protocol);
    int      __stdcall bind   (_sock_fd s, const _sock_addr_raw* name, int namelen);
    int      __stdcall listen (_sock_fd s, int backlog);
    _sock_fd __stdcall accept (_sock_fd s, _sock_addr_raw* addr, int* addrlen);
    int      __stdcall recv   (_sock_fd s, char* buf, int len, int flags);
    int      __stdcall send   (_sock_fd s, const char* buf, int len, int flags);
    int      __stdcall closesocket(_sock_fd s);
    int      __stdcall setsockopt(_sock_fd s, int level, int optname,
                                  const char* optval, int optlen);

    uint16_t __stdcall htons(uint16_t);
    uint32_t __stdcall inet_addr(const char*);

    typedef struct _WSAPollFd {
        _sock_fd fd;
        short    events;
        short    revents;
    } _WSAPollFd;

    int __stdcall WSAPoll(_WSAPollFd* fdArray, unsigned long fds, int timeout);
    ]]

    sock = ffi.load("ws2_32")

    -- One-time Winsock startup (per process).
    local wsad = ffi.new("_WSAData")
    local rc = sock.WSAStartup(0x0202, wsad)  -- 2.2
    if rc ~= 0 then
        error("WSAStartup failed, rc="..tostring(rc))
    end

    close_fn = function(s) return sock.closesocket(s) end

    -- Common Winsock error-code table (subset; unknown codes get
    -- reported as the bare number). Avoids pulling in kernel32's
    -- FormatMessageA which some LuaJIT builds can't resolve.
    local WSA_ERR = {
        [10004] = "interrupted",
        [10009] = "bad file descriptor",
        [10013] = "permission denied",
        [10014] = "bad address",
        [10022] = "invalid argument",
        [10024] = "too many open files",
        [10035] = "would block",
        [10036] = "operation in progress",
        [10037] = "already in progress",
        [10038] = "not a socket",
        [10039] = "destination address required",
        [10040] = "message too long",
        [10041] = "wrong protocol type",
        [10042] = "bad protocol option",
        [10043] = "protocol not supported",
        [10044] = "socket type not supported",
        [10045] = "operation not supported",
        [10046] = "protocol family not supported",
        [10047] = "address family not supported",
        [10048] = "address already in use",
        [10049] = "address not available",
        [10050] = "network is down",
        [10051] = "network unreachable",
        [10052] = "network reset",
        [10053] = "connection aborted",
        [10054] = "connection reset by peer",
        [10055] = "no buffer space",
        [10056] = "already connected",
        [10057] = "not connected",
        [10058] = "socket shut down",
        [10060] = "timeout",
        [10061] = "connection refused",
        [10064] = "host is down",
        [10065] = "no route to host",
    }

    errno_info = function()
        local e = sock.WSAGetLastError()
        local msg = WSA_ERR[e] or string.format("winsock error %d", e)
        return msg, e
    end

    poll_fn = function(pfds, nfds, timeout_ms)
        return sock.WSAPoll(pfds, nfds, timeout_ms)
    end
else
    ffi.cdef[[
    typedef int       _sock_fd;
    typedef uint32_t  _sock_socklen;

    int  socket(int af, int type, int protocol);
    int  bind   (_sock_fd s, const _sock_addr_raw* name, _sock_socklen namelen);
    int  listen (_sock_fd s, int backlog);
    int  accept (_sock_fd s, _sock_addr_raw* addr, _sock_socklen* addrlen);
    long recv   (_sock_fd s, char* buf, unsigned long len, int flags);
    long send   (_sock_fd s, const char* buf, unsigned long len, int flags);
    int  close  (_sock_fd s);
    int  setsockopt(_sock_fd s, int level, int optname,
                    const void* optval, _sock_socklen optlen);

    uint16_t htons(uint16_t);
    uint32_t inet_addr(const char*);

    typedef struct _pollfd_t {
        int   fd;
        short events;
        short revents;
    } _pollfd_t;
    int poll(_pollfd_t* fds, unsigned long nfds, int timeout);

    char* strerror(int);
    ]]

    sock = ffi.C
    close_fn = function(s) return sock.close(s) end
    errno_info = function()
        local e = ffi.errno()
        return ffi.string(sock.strerror(e)), e
    end
    poll_fn = function(pfds, nfds, timeout_ms)
        return sock.poll(pfds, nfds, timeout_ms)
    end
end

-- ------------------------------------------------------------
-- Constants (values differ between platforms!)
-- ------------------------------------------------------------
local AF_INET      = 2
local SOCK_STREAM  = 1
local IPPROTO_TCP  = 6
local SOL_SOCKET   = IS_WINDOWS and 0xFFFF or 1
local SO_REUSEADDR = IS_WINDOWS and 4      or 2
local SO_RCVTIMEO  = IS_WINDOWS and 0x1006 or 20
local SO_SNDTIMEO  = IS_WINDOWS and 0x1005 or 21

-- poll events: Windows uses WSAPoll with POLLRDNORM=0x100;
-- Linux/macOS use POLLIN=0x001.
local POLLIN       = IS_WINDOWS and 0x100 or 1

-- Error codes
local E_AGAIN     = IS_WINDOWS and 10035 or 11    -- WSAEWOULDBLOCK / EAGAIN
local E_TIMEDOUT  = IS_WINDOWS and 10060 or 110   -- WSAETIMEDOUT / ETIMEDOUT
local E_INTR      = IS_WINDOWS and 10004 or 4     -- WSAEINTR / EINTR

local function is_invalid_fd(fd)
    -- Windows SOCKET is uintptr_t, INVALID_SOCKET = (SOCKET)-1 = max uintptr.
    if IS_WINDOWS then
        return tonumber(ffi.cast("intptr_t", fd)) == -1
    else
        return tonumber(fd) < 0
    end
end

local function is_timeout_code(code)
    return code == E_TIMEDOUT or code == E_AGAIN
end

-- ------------------------------------------------------------
-- TCP socket object
-- ------------------------------------------------------------
local Sock = {}
Sock.__index = Sock

local function wrap(fd)
    return setmetatable({
        fd       = fd,
        timeout  = nil,   -- nil = blocking; number = seconds
        buffer   = "",
        closed   = false,
    }, Sock)
end

function Sock:settimeout(sec)
    self.timeout = sec
    if sec == nil or (type(sec) == "number" and sec < 0) then
        return 1
    end
    -- SO_RCVTIMEO / SO_SNDTIMEO affect recv/send. accept()
    -- honours a separate poll() in accept() below.
    local ms = math.floor((sec or 0) * 1000)
    if IS_WINDOWS then
        local v = ffi.new("uint32_t[1]", ms)
        sock.setsockopt(self.fd, SOL_SOCKET, SO_RCVTIMEO, ffi.cast("const char*", v), 4)
        sock.setsockopt(self.fd, SOL_SOCKET, SO_SNDTIMEO, ffi.cast("const char*", v), 4)
    else
        local tv = ffi.new("_sock_timeval[1]")
        tv[0].tv_sec  = math.floor(sec)
        tv[0].tv_usec = math.floor((sec - math.floor(sec)) * 1e6)
        sock.setsockopt(self.fd, SOL_SOCKET, SO_RCVTIMEO,
            ffi.cast("const void*", tv), ffi.sizeof("_sock_timeval"))
        sock.setsockopt(self.fd, SOL_SOCKET, SO_SNDTIMEO,
            ffi.cast("const void*", tv), ffi.sizeof("_sock_timeval"))
    end
    return 1
end

function Sock:close()
    if not self.closed then
        close_fn(self.fd)
        self.closed = true
    end
end

-- Poll for readable, respecting self.timeout. nil timeout blocks forever.
-- Returns true / nil,"timeout" / nil,errmsg.
local function wait_readable(self)
    if self.timeout == nil or self.timeout < 0 then
        return true
    end
    local ms = math.floor(self.timeout * 1000)
    if IS_WINDOWS then
        local p = ffi.new("_WSAPollFd[1]")
        p[0].fd, p[0].events, p[0].revents = self.fd, POLLIN, 0
        local r = poll_fn(p, 1, ms)
        if r == 0 then return nil, "timeout" end
        if r <  0 then return nil, (errno_info()) end
        return true
    else
        local p = ffi.new("_pollfd_t[1]")
        p[0].fd, p[0].events, p[0].revents = self.fd, POLLIN, 0
        local r = poll_fn(p, 1, ms)
        if r == 0 then return nil, "timeout" end
        if r <  0 then
            local msg, code = errno_info()
            if code == E_INTR then return nil, "timeout" end
            return nil, msg
        end
        return true
    end
end

function Sock:accept()
    local ok, err = wait_readable(self)
    if not ok then return nil, err end

    local addr    = ffi.new("_sock_addr_raw[1]")
    local addrlen = IS_WINDOWS
        and ffi.new("int[1]",          ffi.sizeof("_sock_addr_raw"))
        or  ffi.new("_sock_socklen[1]", ffi.sizeof("_sock_addr_raw"))
    local cfd = sock.accept(self.fd, addr, addrlen)
    if is_invalid_fd(cfd) then
        local msg, code = errno_info()
        if is_timeout_code(code) then return nil, "timeout" end
        return nil, msg
    end
    return wrap(cfd)
end

function Sock:send(data)
    if self.closed then return nil, "closed" end
    local len  = #data
    local cbuf = ffi.cast("const char*", data)
    local sent = 0
    while sent < len do
        local n = tonumber(sock.send(self.fd, cbuf + sent, len - sent, 0))
        if n <= 0 then
            local msg, code = errno_info()
            if is_timeout_code(code) then return nil, "timeout", sent end
            return nil, msg, sent
        end
        sent = sent + n
    end
    return sent
end

-- Internal: pull some bytes from the kernel into self.buffer.
local CHUNK = 4096
local function read_chunk(self)
    local cbuf = ffi.new("char[?]", CHUNK)
    local n = tonumber(sock.recv(self.fd, cbuf, CHUNK, 0))
    if n > 0 then
        self.buffer = self.buffer .. ffi.string(cbuf, n)
        return true
    elseif n == 0 then
        return nil, "closed"
    else
        local msg, code = errno_info()
        if is_timeout_code(code) then return nil, "timeout" end
        return nil, msg
    end
end

function Sock:receive(pattern)
    pattern = pattern or "*l"
    if self.closed and #self.buffer == 0 then return nil, "closed" end

    if pattern == "*l" or pattern == "l" then
        while true do
            local nl = self.buffer:find("\n", 1, true)
            if nl then
                local line = self.buffer:sub(1, nl - 1)
                self.buffer = self.buffer:sub(nl + 1)
                if line:sub(-1) == "\r" then line = line:sub(1, -2) end
                return line
            end
            local ok, err = read_chunk(self)
            if not ok then
                if #self.buffer > 0 then
                    local got = self.buffer; self.buffer = ""
                    return nil, err, got
                end
                return nil, err
            end
        end

    elseif type(pattern) == "number" then
        while #self.buffer < pattern do
            local ok, err = read_chunk(self)
            if not ok then
                if #self.buffer > 0 then
                    local got = self.buffer; self.buffer = ""
                    return nil, err, got
                end
                return nil, err
            end
        end
        local data = self.buffer:sub(1, pattern)
        self.buffer = self.buffer:sub(pattern + 1)
        return data

    elseif pattern == "*a" or pattern == "a" then
        while true do
            local ok, err = read_chunk(self)
            if not ok then
                local got = self.buffer; self.buffer = ""
                if err == "closed" then return got end
                return nil, err, got
            end
        end
    end

    return nil, "unsupported pattern: "..tostring(pattern)
end

-- ------------------------------------------------------------
-- Module interface
-- ------------------------------------------------------------
local M = { _VERSION = "ffisocket 0.1" }

function M.bind(host, port, backlog)
    local fd = sock.socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
    if is_invalid_fd(fd) then return nil, (errno_info()) end

    -- SO_REUSEADDR so we can rebind quickly after restart
    local one = ffi.new("int[1]", 1)
    sock.setsockopt(fd, SOL_SOCKET, SO_REUSEADDR,
        ffi.cast("const char*", one), 4)

    local addr = ffi.new("_sock_addr_in")
    addr.sin_family = AF_INET
    addr.sin_port   = sock.htons(port)
    if host == nil or host == "" or host == "*" or host == "0.0.0.0" then
        addr.sin_addr.s_addr = 0
    else
        addr.sin_addr.s_addr = sock.inet_addr(host)
    end
    for i = 0, 7 do addr.sin_zero[i] = 0 end

    if sock.bind(fd,
            ffi.cast("_sock_addr_raw*", addr),
            ffi.sizeof("_sock_addr_in")) ~= 0 then
        local msg = errno_info()
        close_fn(fd)
        return nil, msg
    end

    if sock.listen(fd, backlog or 16) ~= 0 then
        local msg = errno_info()
        close_fn(fd)
        return nil, msg
    end

    return wrap(fd)
end

-- LuaSocket compat: socket.tcp() returns an unconnected socket,
-- used for client connects. Not needed for our server; we stub
-- it out so code that probes for its presence gets a clean nil.
function M.tcp()
    return nil, "not implemented in ffi-socket"
end

-- LuaSocket compat: sleep(n) sleeps n seconds.
if IS_WINDOWS then
    ffi.cdef[[ void __stdcall Sleep(unsigned long dwMilliseconds); ]]
    function M.sleep(n) ffi.C.Sleep(math.floor(n * 1000)) end
else
    ffi.cdef[[ int usleep(unsigned int usec); ]]
    function M.sleep(n) ffi.C.usleep(math.floor(n * 1e6)) end
end

-- LuaSocket compat: gettime() returns seconds as a float.
function M.gettime()
    return os.time()  -- second-precision; good enough for logging
end

return M