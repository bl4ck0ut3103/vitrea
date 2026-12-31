-- Data and control stages share these identifiers. An entity's quality is
-- independent of the optical grade of its fibre. Keep the 50% names intact.
local optics=require("shared.config.optics")
local G={list={},by_name={},by_purity={},unit=optics.unit}
local family,percent={},{}
local function add(purity,prefix,splitter_research)
  local grade=optics.grades[purity]
  local row={purity=purity,prefix=prefix,cost=grade.cost,splitter_research=splitter_research,
    split_share=grade.split_share,triple_share=grade.triple_share,
    tee_share=grade.tee_share,cross_share=grade.cross_share,
    guide=prefix.."light-guide",bridge=prefix.."light-bridge",splitter=prefix.."beam-splitter"}
  G.list[#G.list+1]=row
  G.by_purity[purity]=row
  G.by_name[row.guide],G.by_name[row.bridge],G.by_name[row.splitter]=row,row,row
  family[row.guide],family[row.bridge],family[row.splitter]="vitrea-light-guide","vitrea-light-bridge","vitrea-beam-splitter"
  percent[row.cost]=purity
end
add(50,"vitrea-","vitrea-beam-splitting")
add(75,"vitrea-clarified-","vitrea-vacuum-fining")
add(95,"vitrea-optical-","vitrea-precision-fibre-optics")
add(100,"vitrea-ultra-low-loss-","vitrea-ultra-low-loss-fibre-optics")
-- An ordinary guide still pays its tile cost and, where applicable, one
-- bend. At a junction the outlet fraction replaces the bend penalty.
function G.guide_share(name,count)
  if count<2 then return 1 end
  local grade=type(name)=="number" and G.by_purity[name] or G.by_name[name]
  return count==2 and grade.tee_share or grade.cross_share
end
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
