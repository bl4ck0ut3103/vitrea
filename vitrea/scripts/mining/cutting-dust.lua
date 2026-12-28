-- One tint per spindle keeps the blue and lilac prismatic streams
-- distinct. These colours never affect the metal, enamel or stone.
local palette={
  prismatic={{.52,.32,1},{.29,.59,1}},
  sulfur={{1,.89,.23},{1,.79,.095}},
  carbonic={{.275,.27,.29},{.39,.39,.405}}
}
local M={}
function M.stop(r)
  if r.dusting then
    r.dusting=false
    r.powder_a.visible=false
    r.powder_b.visible=false
  end
end
function M.pose(r,p,layer)
  if not (p.slot>=12 and p.slot<60 and r.working and not r.rest and r.crystal) then
    M.stop(r)
    return
  end
  local name="vitrea-cut-dust-"..r.size.."-"
  local a,b=name.."0-"..p.id,name.."1-"..p.id
  if not r.powder_a then
    local pair=palette[r.crystal:match("^%a+")] or palette.prismatic
    r.powder_a=layer(r,a,p.left,pair[1])
    r.powder_b=layer(r,b,p.right,pair[2])
  else
    r.powder_a.sprite=a
    r.powder_b.sprite=b
    if not r.dusting then
      r.powder_a.render_layer=p.left
      r.powder_b.render_layer=p.right
      r.powder_a.visible=true
      r.powder_b.visible=true
    end
  end
  r.dusting=true
end
return M
