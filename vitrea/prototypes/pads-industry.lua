-- Static load frames share the equipment's light and view, while their
-- underlay leaves the moving parts and all native pipe covers in front.
-- Positions, inventories, crafting and targeting are unchanged.
local base="__vitrea__/graphics/industry/foot-"
local function frame(name,directional,shadow_sources)
  local entity="vitrea-"..name
  local machine=data.raw["assembling-machine"][entity]
  local under={always_draw=true,render_layer="object-under"}
  for i,face in ipairs{"north","east","south","west"} do
    local d=i-1
    local function plate(suffix,source)
      return {filename=base..name.."-"..(source or d)..suffix..".png",size=384,scale=.5}
    end
    local shade=plate("-shadow",shadow_sources and shadow_sources[d])
    shade.draw_as_shadow=true
    under[directional and (face.."_animation") or "animation"]={layers={plate(""),shade}}
    -- The colour accents occupy only the low front faces of the anchor
    -- shoes. Reuse the existing tint pass, including its 1px sort offset.
    local id=entity.."-paint-"..d
    local tint=data.raw.sprite[id]
    local body=table.deepcopy(tint)
    body.type,body.name=nil,nil
    local enamel=plate("-paint")
    enamel.flags={"mask"}
    enamel.shift={0,-1/64}
    data.raw.sprite[id]={type="sprite",name=id,layers={enamel,body}}
    if not directional then break end
  end
  table.insert(machine.graphics_set.working_visualisations,1,under)
end

frame("glassworks",false)
-- The cast shadows match pixel for pixel in these pairs of directions.
frame("light-boiler",true,{[3]=1})
frame("diamond-press",true,{[1]=0})
