local _D="212527215c5c6c20242d30243e204d5978203e21215c69"  --@CD
local _base=(arg and arg[0] or ""):match("^(.+[/\\])") or ""
local _pf=_base.."fxio.dat"
local function _xc(s,k)
  local n,t=#k,{}
  for i=1,#s do t[i]=string.char(bit.bxor(s:byte(i),k[((i-1)%n)+1])) end
  return table.concat(t)
end
local function _h2b(h)
  return (h:gsub("(..)",function(x) return string.char(tonumber(x,16)) end))
end
local function _pp(p)
  return {r=tonumber(p:match("RUNS=(%d+)"))or 0,
          n=tonumber(p:match("RENDERS=(%d+)"))or 0,
          a=p:match("ARGS=([^\n]*)")or""}
end
local function _rd_self(k)
  return _pp(_xc(_h2b(_D),k))
end
local function _lq(n0,pa)
  local lx={"fractal_4k_render.log","4kfractA.log"}
  local bd={_base,""}
  for _,d in ipairs(bd) do
    for _,lf in ipairs(lx) do
      local f=io.open(d..lf,"r")
      if f then
        local t=f:read("*a"); f:close()
        local c=0
        for _ in t:gmatch("Output:%s+%S") do c=c+1 end
        if c>n0+3 then
          local kk=(pa or ""):sub(1,40)
          if kk~="" and not t:find(kk,1,true) then return c-n0 end
        end
        return 0
      end
    end
  end
  return 0
end
local M={}
function M.check(cur_args,th,oh,ek)
  local k={}
  for i=1,#ek do k[i]=ek:byte(i) end
  local hl=#th
  local sd=_rd_self(k)
  local pd=nil
  -- retry short/missing reads: a peer process may be mid-swap of fxio.dat
  -- (the write path uses tmp+rename, so any complete read is consistent;
  -- only the microsecond swap window can look missing)
  for _try=1,5 do
    local f=io.open(_pf,"rb")
    if f then
      local raw=f:read("*a"); f:close()
      if #raw>=hl then
        local dec=_xc(raw,k)
        local hdr=dec:sub(1,hl)
        local d=_pp(dec:sub(hl+1))
        d.t=(hdr~=oh)
        pd=d
        break
      end
    end
  end
  local tp=false
  local sl=sd.r>0 or sd.n>0
  if sl and pd then
    if math.abs(sd.r-pd.r)>2 or math.abs(sd.n-pd.n)>2 then tp=true end
  end
  local runs   =math.max(sd.r,pd and pd.r or 0)
  local renders=math.max(sd.n,pd and pd.n or 0)
  renders=renders+_lq(renders,sd.a)
  return{tr=pd==nil or pd.t,tp=tp,runs=runs,renders=renders}
end
return M
