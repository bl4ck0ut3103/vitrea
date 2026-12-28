-- Data and control stages share these identifiers. An entity's quality is
-- independent of the optical grade of its fibre. Keep the 50% names intact.
local G={list={},by_name={},by_purity={},unit=30}
local family,percent={},{}
local function add(purity,prefix,cost)
  local row={purity=purity,prefix=prefix,cost=cost,
    guide=prefix.."light-guide",bridge=prefix.."light-bridge"}
  G.list[#G.list+1]=row
  G.by_purity[purity]=row
  G.by_name[row.guide],G.by_name[row.bridge]=row,row
  family[row.guide],family[row.bridge]="vitrea-light-guide","vitrea-light-bridge"
  percent[cost]=purity
end
add(50,"vitrea-",30)
add(75,"vitrea-clarified-",24)
add(95,"vitrea-optical-",20)
add(100,"vitrea-ultra-low-loss-",15)
function G.name(e)
  local name=e.name
  return name=="entity-ghost" and e.ghost_name or name
end
function G.kind(name) return family[name] or name end
function G.step(name)
  local row=G.by_name[name]
  return row and row.cost or G.unit
end
function G.purity(step) return percent[step] or 50 end
return G
