-- ============================================================
--  c3lua.lua  -  pure-Lua 3D bicomplex ("triplex") arithmetic
--
--  A faithful CPU port of the c3_* OpenCL helpers in complexc.lua, for
--  the pure-Lua renderers (orbitwalk.lua, esheep.lua) that cannot call the
--  GPU kernel.  A 3D number is (a, b, c) = a + b*i + c*j with the same
--  algebra complexc.lua uses:
--      i*i = -1, j*j = -1, i*j = 0     (bicomplex / "triplex" projection)
--  Transcendental functions use the radial decomposition of the imaginary
--  part (v = sqrt(b^2+c^2)) so the (b,c) direction is preserved, matching
--  the c3_sin / c3_exp / c3_log derivations in complexc.lua exactly.
--
--  Every function returns THREE reals (a,b,c) so calls chain naturally:
--      local ar,ai,aj = c3.sqr(zr,zi,zj)
-- ============================================================

local sqrt, sin, cos, exp, log = math.sqrt, math.sin, math.cos, math.exp, math.log
local sinh = function(x) local e=exp(x); return (e-1/e)*0.5 end
local cosh = function(x) local e=exp(x); return (e+1/e)*0.5 end
local atan2 = math.atan2 or function(y,x) return math.atan(y,x) end
local abs = math.abs
local EPS = 1e-12
local LN10 = math.log(10)

local M = {}

-- ── algebra ─────────────────────────────────────────────
function M.add(a,b,c, d,e,f) return a+d, b+e, c+f end
function M.sub(a,b,c, d,e,f) return a-d, b-e, c-f end
function M.scale(s, a,b,c)   return s*a, s*b, s*c end
function M.neg(a,b,c)        return -a, -b, -c end

-- bicomplex multiply (i*j = 0 projection)
function M.mul(a,b,c, d,e,f)
    return a*d - b*e - c*f,
           a*e + b*d,
           a*f + c*d
end

function M.inv(a,b,c)
    local nsq = a*a + b*b + c*c
    if nsq < EPS then return 0,0,0 end
    local s = 1/nsq
    return a*s, -b*s, -c*s
end
function M.div(a,b,c, d,e,f)
    local ir,ii,ij = M.inv(d,e,f)
    return M.mul(a,b,c, ir,ii,ij)
end

function M.abs_scalar(a,b,c) return sqrt(a*a+b*b+c*c) end
function M.norm_sq(a,b,c)    return a*a+b*b+c*c end
function M.conj(a,b,c)       return a, -b, -c end
function M.flip(a,b,c)       return a, c, b end
function M.cabs_fold(a,b,c)  return abs(a), abs(b), abs(c) end   -- burning-ship fold
function M.normalize(a,b,c)
    local n = M.abs_scalar(a,b,c)
    if n < EPS then return 0,0,0 end
    local s = 1/n; return a*s, b*s, c*s
end

-- ── powers ──────────────────────────────────────────────
function M.sqr(a,b,c)
    return a*a - b*b - c*c, 2*a*b, 2*a*c
end
function M.cube(a,b,c)
    local sr,si,sj = M.sqr(a,b,c)
    return M.mul(sr,si,sj, a,b,c)
end
function M.pow_n(a,b,c, n)
    local rr,ri,rj = 1,0,0
    local ba,bb,bc = a,b,c
    local m = (n < 0) and -n or n
    while m > 0 do
        if m % 2 == 1 then rr,ri,rj = M.mul(rr,ri,rj, ba,bb,bc) end
        ba,bb,bc = M.sqr(ba,bb,bc)
        m = math.floor(m/2)
    end
    if n < 0 then return M.inv(rr,ri,rj) end
    return rr,ri,rj
end

-- ── exp / log / sqrt / pow (radial) ─────────────────────
function M.exp(a,b,c)
    local ea = exp(a)
    local v  = sqrt(b*b + c*c)
    local cosv = cos(v)
    local sinc = (v < EPS) and 1 or (sin(v)/v)
    return ea*cosv, ea*sinc*b, ea*sinc*c
end
function M.log(a,b,c)
    local r = M.abs_scalar(a,b,c)
    local v = sqrt(b*b + c*c)
    local theta = atan2(v, a)
    local sinc = (v < EPS) and 0 or (theta/v)
    return log(r < EPS and EPS or r), sinc*b, sinc*c
end
function M.log10(a,b,c)
    local lr,li,lj = M.log(a,b,c); local s = 1/LN10
    return lr*s, li*s, lj*s
end
function M.sqrt(a,b,c)
    local v = sqrt(b*b + c*c)
    if v < EPS then
        if a >= 0 then return sqrt(a), 0, 0
        else return 0, sqrt(-a), 0 end
    end
    local mag2 = a*a + v*v
    local mag  = sqrt(sqrt(mag2 > 0 and mag2 or 0))
    local theta = atan2(v, a) * 0.5
    local out_re = mag*cos(theta)
    local out_im = mag*sin(theta)
    local proj = out_im / v
    return out_re, proj*b, proj*c
end
function M.pow(a,b,c, d,e,f)      -- z^w = exp(w*log(z))
    local lr,li,lj = M.log(a,b,c)
    local mr,mi,mj = M.mul(d,e,f, lr,li,lj)
    return M.exp(mr,mi,mj)
end
function M.pow_real(a,b,c, s) return M.pow(a,b,c, s,0,0) end

-- ── trig (radial decomposition) ─────────────────────────
function M.sin(a,b,c)
    local v = sqrt(b*b + c*c)
    local ch = cosh(v)
    local svv = (v < EPS) and 1 or (sinh(v)/v)
    local s = cos(a)*svv
    return sin(a)*ch, s*b, s*c
end
function M.cos(a,b,c)
    local v = sqrt(b*b + c*c)
    local ch = cosh(v)
    local svv = (v < EPS) and 1 or (sinh(v)/v)
    local s = -sin(a)*svv
    return cos(a)*ch, s*b, s*c
end
function M.tan(a,b,c)
    local sr,si,sj = M.sin(a,b,c); local cr,ci,cj = M.cos(a,b,c)
    return M.div(sr,si,sj, cr,ci,cj)
end
function M.cot(a,b,c)
    local sr,si,sj = M.sin(a,b,c); local cr,ci,cj = M.cos(a,b,c)
    return M.div(cr,ci,cj, sr,si,sj)
end
function M.sinh(a,b,c)
    local e1r,e1i,e1j = M.exp(a,b,c)
    local e2r,e2i,e2j = M.exp(-a,-b,-c)
    return 0.5*(e1r-e2r), 0.5*(e1i-e2i), 0.5*(e1j-e2j)
end
function M.cosh(a,b,c)
    local e1r,e1i,e1j = M.exp(a,b,c)
    local e2r,e2i,e2j = M.exp(-a,-b,-c)
    return 0.5*(e1r+e2r), 0.5*(e1i+e2i), 0.5*(e1j+e2j)
end
function M.tanh(a,b,c)
    local sr,si,sj = M.sinh(a,b,c); local cr,ci,cj = M.cosh(a,b,c)
    return M.div(sr,si,sj, cr,ci,cj)
end

-- name -> function, for formula dispatch by string
M.FN = {
    sqr=M.sqr, cube=M.cube, exp=M.exp, log=M.log, log10=M.log10, sqrt=M.sqrt,
    sin=M.sin, cos=M.cos, tan=M.tan, cot=M.cot,
    sinh=M.sinh, cosh=M.cosh, tanh=M.tanh,
    inv=M.inv, conj=M.conj, flip=M.flip, abs=M.cabs_fold, normalize=M.normalize,
}

return M
