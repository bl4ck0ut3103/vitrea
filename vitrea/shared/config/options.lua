-- The same declarations create the startup menu and read its values in
-- both the data and control stages. Only settings.lua supplies a catalog.
local O={}
local function option(kind,key,default,lo,hi,order)
  local name="vitrea-"..key
  local value=default
  if O.catalog then
    O.catalog[#O.catalog+1]={type=kind.."-setting",name=name,setting_type="startup",
      default_value=default,minimum_value=lo,maximum_value=hi,order=order}
  elseif settings and settings.startup then
    value=settings.startup[name].value
  end
  local function valid(n)
    return type(n)=="number" and n>=lo and n<=hi and (kind~="int" or n%1==0)
  end
  assert(valid(default) and valid(value),"Invalid Vitrea setting: "..name)
  return value
end
function O.int(...) return option("int",...) end
function O.double(...) return option("double",...) end
return O
