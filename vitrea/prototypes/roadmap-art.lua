-- Vitrea's industrial collection. Every sheet uses 64 render pixels per tile.
local A={}
local root="__vitrea__/graphics/"
local dir=root.."roadmap/"
local sw="optical-switch"
local radar="optical-radar"
local cell="pulse-accumulator"
local beacon="resonance-beacon"
local sensor="seismic-sensor"
local keys={[sw]={160,0},[cell]={224,.625},[radar]={320,.75},[beacon]={320,.75},[sensor]={128,.5}}
local function source(key,ext)
  local info=keys[key]
  return {filename=dir..key..ext..".png",width=info[1],height=info[1],scale=.5,shift={0,-info[2]}}
end
local function shade(key)
  local t=source(key,"-shadow")
  t.draw_as_shadow=true
  if key==radar then t.width,t.height,t.shift=320,192,{1+4/64,0}
  elseif key==sw then t.width,t.height,t.shift=192,160,{.25,0}
  else t.width,t.height,t.shift=t.width+64,t.height,{1,0} end
  return t
end
function A.icon(key)
  return "__vitrea__/icons/"..key..".png"
end
function A.tech(key)
  return root.."technology/"..key..".png"
end
function A.art(key)
  -- The beacon's resting pose is the top-left cell of its running sheet.
  local body=source(key,key==beacon and "-run" or "")
  if key==beacon then body.width,body.height,body.shift=192,272,{0,-42/64} end
  return {layers={body,shade(key)}}
end
function A.light(key)
  local t=source(key,"-light")
  t.draw_as_glow=true
  t.blend_mode="additive"
  return t
end
function A.switch(d,mirrored)
  local i=d+(mirrored and 4 or 0)
  local b,s=source(sw,""),shade(sw)
  b.x,s.x=i*b.width,i*s.width
  return {layers={b,s}}
end
function A.switch_wire(d,mirrored)
  local x,y=mirrored and -.55 or .55,.49
  for i=1,d do x,y=-y,x end
  return {x,y-.24}
end
for i=0,7 do
  for _,kind in ipairs{"paint","a","b"} do
    local layer=source(sw,"-"..kind)
    layer.type,layer.name="sprite","vitrea-"..sw.."-"..kind.."-"..i
    layer.x,layer.shift=i*layer.width,{0,-keys[sw][2]-1/64}
    layer.flags={"mask"}
    if kind~="paint" then layer.draw_as_glow=true end
    data:extend{layer}
  end
end
function A.install_energy()
  local r=data.raw.radar["vitrea-"..radar]
  if r then
    local b,s=source(radar,""),shade(radar)
    -- One revolution takes 100 ticks at the inherited speed of .01.
    b.width,b.height=192,288
    for _,q in ipairs{b,s} do q.direction_count,q.line_length,q.apply_projection=100,10,false end
    r.pictures={layers={b,s}}
    r.integration_patch,r.water_reflection=nil,nil
  end
  local a=data.raw.accumulator["vitrea-"..cell]
  if a then
    local function phase(ext)
      local base=A.art(cell)
      for _,f in ipairs(base.layers) do f.repeat_count=24 end
      local x=source(cell,ext)
      x.line_length,x.frame_count,x.draw_as_glow,x.blend_mode=6,24,true,"additive"
      base.layers[#base.layers+1]=x
      return base
    end
    a.chargable_graphics={picture=A.art(cell),charge_animation=phase("-charge"),discharge_animation=phase("-discharge"),
      charge_cooldown=30,discharge_cooldown=60}
    a.water_reflection=nil
  end
end
return A
