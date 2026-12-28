-- The index, live solver and planner must agree on every optical tile.
local grades=require("shared.fibre-grades")
local stride=2097152
local X,Y={[0]=0,1,0,-1},{[0]=-1,0,1,0}
local M={stride=stride,steps={[0]=-1,stride,1,-stride}}
function M.key(p) return math.floor(p.x)*stride+math.floor(p.y) end
function M.direction(e) return math.floor((e.direction+2)/4)%4 end
function M.shift(p,d,n) return {x=p.x+n*X[d],y=p.y+n*Y[d]} end

-- A recessed guide can pass below a span. Only the planner also considers
-- ghosts of permanent structures when checking the clearance.
local transient={resource=true,character=true,unit=true,corpse=true,fish=true,car=true,
  ["spider-vehicle"]=true,["spider-leg"]=true,["tile-ghost"]=true,["item-entity"]=true,
  ["item-request-proxy"]=true,["construction-robot"]=true,["logistic-robot"]=true,
  ["combat-robot"]=true,["flying-text"]=true,particle=true,smoke=true,
  projectile=true,beam=true,stream=true,explosion=true,fire=true,sticker=true,
  ["highlight-box"]=true,["deconstructible-tile-proxy"]=true}
function M.blocked(surface,p,preview)
  if surface.get_tile(p).name=="vt-glass-crest" then return true end
  for _,e in ipairs(surface.find_entities_filtered{area={{p.x-.46,p.y-.46},{p.x+.46,p.y+.46}}}) do
    if not transient[e.type] and (preview or e.type~="entity-ghost") and
       grades.kind(grades.name(e))~="vitrea-light-guide" and e.name~="vitrea-light-fissure" then
      local b=e.bounding_box
      if b.right_bottom.x>b.left_top.x and b.right_bottom.y>b.left_top.y then return true end
    end
  end
  return false
end
return M
