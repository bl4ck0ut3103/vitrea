-- Data and control stages share these identifiers. An entity's quality is
-- independent of the optical grade of its fibre. Keep the 50% names intact.
local G={list={},by_name={},by_purity={},unit=30}
local family,percent={},{}
local function add(purity,prefix,cost,split_share,triple_share,splitter_research)
  local row={purity=purity,prefix=prefix,cost=cost,split_share=split_share,triple_share=triple_share,splitter_research=splitter_research,
    guide=prefix.."light-guide",bridge=prefix.."light-bridge",splitter=prefix.."beam-splitter"}
  G.list[#G.list+1]=row
  G.by_purity[purity]=row
  G.by_name[row.guide],G.by_name[row.bridge],G.by_name[row.splitter]=row,row,row
  family[row.guide],family[row.bridge],family[row.splitter]="vitrea-light-guide","vitrea-light-bridge","vitrea-beam-splitter"
  percent[cost]=purity
end
-- Each outlet retains this fraction of the incoming signal. Only the
-- guides and bridges change the distance cost of the route.
add(50,"vitrea-",30,.80,.75,"vitrea-beam-splitting")
add(75,"vitrea-clarified-",24,.85,.81,"vitrea-vacuum-fining")
add(95,"vitrea-optical-",20,.88,.85,"vitrea-precision-fibre-optics")
add(100,"vitrea-ultra-low-loss-",15,.90,.89,"vitrea-ultra-low-loss-fibre-optics")
function G.split_share(grade,count)
  if type(grade)=="number" then grade=G.by_purity[grade] end
  return count==3 and grade.triple_share or grade.split_share
end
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
