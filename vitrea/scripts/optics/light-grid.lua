-- The index, live solver and planner must agree on every optical tile.
local grades=require("shared.fibre-grades")
local stride=2097152
local X,Y={[0]=0,1,0,-1},{[0]=-1,0,1,0}
local M={stride=stride,steps={[0]=-1,stride,1,-stride}}
function M.key(p) return math.floor(p.x)*stride+math.floor(p.y) end
function M.direction(e) return math.floor((e.direction+2)/4)%4 end
function M.shift(p,d,n) return {x=p.x+n*X[d],y=p.y+n*Y[d]} end

-- Only the planner considers ghosts of permanent structures.
local transient={resource=true,character=true,unit=true,corpse=true,fish=true,car=true,
  ["spider-vehicle"]=true,["spider-leg"]=true,["tile-ghost"]=true,["item-entity"]=true,
  ["item-request-proxy"]=true,["construction-robot"]=true,["logistic-robot"]=true,
  ["combat-robot"]=true,["flying-text"]=true,particle=true,smoke=true,
  projectile=true,beam=true,stream=true,explosion=true,fire=true,sticker=true,
  ["highlight-box"]=true,["deconstructible-tile-proxy"]=true}
-- These families fit between the towers, never on a guide or a tower.
-- Limit the footprint as well: the Spectrum Reactor is a container and
-- several Vitrea optics use a constant combinator for their controls.
local low={
  ["transport-belt"]=true,["underground-belt"]=true,splitter=true,
  ["linked-belt"]=true,loader=true,["loader-1x1"]=true,
  pipe=true,["pipe-to-ground"]=true,["heat-pipe"]=true,["infinity-pipe"]=true,
  inserter=true,container=true,["logistic-container"]=true,
  ["linked-container"]=true,["infinity-container"]=true,
  ["arithmetic-combinator"]=true,["decider-combinator"]=true,
  ["selector-combinator"]=true,["constant-combinator"]=true,
  ["display-panel"]=true,lamp=true
}
local function fits_under(name)
  local proto=prototypes.entity[name]
  if not low[proto.type] or proto.tile_width*proto.tile_height>2 then return false end
  return proto.type~="constant-combinator" or name:sub(1,7)~="vitrea-"
end
local function blocked(surface,p,preview,span)
  local tile=surface.get_tile(p)
  -- The other tower can disappear with its chunk. An ungenerated tile
  -- contains no obstacle to report, but cannot host a proposed guide.
  if not tile.valid then return not span end
  if tile.name=="vt-glass-crest" then return true end
  local pending
  for _,e in ipairs(surface.find_entities_filtered{area={{p.x-.46,p.y-.46},{p.x+.46,p.y+.46}}}) do
    if not transient[e.type] then
      local name=grades.name(e)
      if grades.kind(name)~="vitrea-light-guide" and name~="vitrea-light-fissure" and
         not (span and fits_under(name)) then
        local b=e.bounding_box
        if b.right_bottom.x>b.left_top.x and b.right_bottom.y>b.left_top.y and
           not (preview and (span or grades.by_name[e.name]) and e.type~="entity-ghost" and e.to_be_deconstructed()) then
          if preview or e.type~="entity-ghost" then return true,nil,e end
          pending=e
        end
      end
    end
  end
  return false,pending
end
function M.blocked(surface,p,preview)
  return blocked(surface,p,preview,false)
end
function M.span_blocked(surface,p,node,preview)
  if node and (node.kind~="vitrea-light-guide" or node.docks) then return true end
  return blocked(surface,p,preview,true)
end
return M
