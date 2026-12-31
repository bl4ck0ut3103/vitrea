local mining=require("shared.config.mining")
local ore="vitrea-prismatic-crystal"
local icon="__vitrea__/icons/prismatic-crystal.png"
-- Factorio rolls a whole batch per mining cycle. Productivity, quality
-- and the drill's drain percentage remain native, including the last point.
local function batch(item,rate)
  return {mining_time=mining.mining_time(rate),results={{type="item",name=item,amount=mining.batch}}}
end
data:extend{
  {type="resource-category",name="vitrea-reef"},
  {type="item",name=ore,icon=icon,icon_size=64,subgroup="raw-resource",
    order="z[vitrea]-c",stack_size=50,weight=4*kg},
  -- The drill targets a single tile at the centre of a much larger outcrop.
  -- Fractional stages are relative to each deposit's own initial amount.
  {type="resource",name=ore,icon=icon,icon_size=64,flags={"placeable-neutral"},
    category="vitrea-reef",order="z[vitr]-c",minable=batch(ore,mining.prismatic_rate),
    -- Keep each formation's native map readout separate from nearby roots.
    resource_patch_search_radius=1,
    map_color={179,135,237},mining_visualisation_tint={.77,.57,1},
    -- Protect the solid root without broadening the drill's mining target.
    collision_mask={layers={resource=true,is_lower_object=true,transport_belt=true,["vitrea-guide-layer"]=true}},
    collision_box={{-.45,-.45},{.45,.45}},selection_box={{-1.97,-2.36},{1.97,1}},
    stage_counts={1},stages={sheet={filename="__core__/graphics/empty.png",
      size=1,frame_count=1,variation_count=1}}}
}
for _,v in ipairs{
    {"sulfur","sulfur",{243,202,52},{1,.82,.16}},
    {"carbonic","carbon",{38,46,68},{.39,.47,.59}}
} do
  local crystal=table.deepcopy(data.raw.resource[ore])
  crystal.name="vitrea-"..v[1].."-crystal"
  crystal.icon="__vitrea__/icons/"..v[1].."-crystal.png"
  crystal.order="z[vitr]-d-"..v[1]
  crystal.minable=batch(v[2],mining.bulk_rate)
  crystal.map_color,crystal.mining_visualisation_tint=v[3],v[4]
  data:extend{crystal}
end
data.raw.resource[ore].localised_description={"entity-description."..ore,tostring(mining.batch)}

local path="__vitrea-graphics-2__/graphics/fields/"
local function field(stem,phase,variant,shadow,k)
  local w,h=shadow and 288 or 336,shadow and 128 or 336
  return {filename=path..stem..(shadow and "-shadow" or "")..".png",
    x=(variant-1)*w,y=(phase-1)*h,width=w,height=h,
    scale=(shadow and 1 or 32/56)*k,shift=shadow and {1.75*k,0} or {0,-1.25*k}}
end
for _,kind in ipairs{"sulfur","carbonic","prismatic"} do
  for _,size in ipairs{"large","medium","small"} do
    local stem=kind.."-"..size
    for phase=1,4 do for variant=1,10 do
      local body=field(stem,phase,variant,false,1)
      local shade=field(stem,phase,variant,true,1)
      body.type,shade.type="sprite","sprite"
      body.name="vitrea-field-"..stem.."-"..variant.."-"..phase
      shade.name=body.name.."-shadow"
      data:extend{body,shade}
    end end
  end
end
data:extend{{type="animation",name="vitrea-field-shatter",filename=path.."shatter.png",
  width=320,height=320,scale=.76,shift={0,-1.03},frame_count=32,line_length=8}}

-- These are loose fragments, not drill targets. Fixed contents let a
-- player budget the starter acid from the size of each visible shard.
for i,amount in ipairs{50,90,130} do
  local k=.14+.059*i
  local body=field("sulfur-small",1,i*2,false,k)
  local shade=field("sulfur-small",1,i*2,true,k)
  shade.draw_as_shadow,shade.tint=true,{0,0,0,.37}
  data:extend{{type="simple-entity",name="vitrea-sulfur-shard-"..i,
    icon="__vitrea__/icons/sulfur-crystal.png",order="z[vitr]-e-"..i,flags={"placeable-neutral"},
    minable={mining_time=.55+.19*i,results={{type="item",name="sulfur",amount=amount}}},
    max_health=120,collision_box={{-.29,-.23},{.29,.23}},selection_box={{-.57,-3.5*k},{.57,.35}},
    map_color={247,221,112},picture={layers={body,shade}}}}
  data:extend{{type="optimized-decorative",name="vitrea-sulfur-dust-"..i,
    order="z[vitr]-f-"..i,render_layer="decorative",collision_box={{-.4,-.4},{.4,.4}},
    pictures={{filename=path.."sulfur-dust-"..i..".png",size=448,scale=1.03}}}}
end

-- Both the resting formation and the excavator use the same Blender frames.
local function frames(pass,w,h,shift)
  for hit=1,4 do
    local path="__vitrea__/graphics/mining/break-"..hit..pass..".png"
    local prefix="vitrea-break"..pass.."-"..hit.."-"
    for i=0,15 do
      data:extend{{type="sprite",name=prefix..i,filename=path,
        width=w,height=h,x=(i%4)*w,y=math.floor(i/4)*h,shift=shift,scale=.5}}
    end
  end
end
frames("",448,448,{0,-1.25})
frames("-shadow",576,384,{1,0})
