-- Every fibre grade has an independent item, upgrade target and health pool.
-- Keep the original identities intact, including their placement and graphics.
local grades=require("shared.fibre-grades").list
local labels=require("shared.optical-labels")
local function collar(base,sheet,grade)
  return {filename="__vitrea__/graphics/fibre/"..sheet.."-"..grade.purity..".png",
    x=base.x,y=base.y,width=base.width,height=base.height,scale=base.scale,shift=base.shift}
end
local function sleeve(grade,body,i)
  local sheet=body=="glass-riser" and body.."-"..i or body
  for _,variant in ipairs{"-","-out-"} do
    local name=body..variant..i
    local metal=table.deepcopy(data.raw.sprite["vitrea-"..name])
    metal.type,metal.name=nil,nil
    -- Elbows can include a separate quartz channel. Register the grade
    -- collar against the full casting, retaining the channel underneath.
    local layers=metal.layers or {metal}
    layers[#layers+1]=collar(layers[1],sheet,grade)
    data:extend{{type="sprite",name=grade.prefix..name,layers=layers}}
  end
end
local function mark(e,grade,field)
  if field=="guide" then
    for i=1,16 do
      local layers=e.pictures[i].layers
      table.insert(layers,2,collar(layers[1],"light-guide",grade))
    end
    -- Variation 17 is intentionally empty under the full-height terminal.
    -- Keep its marking on that casting, including outlets and blind ends.
    for _,i in ipairs{0,1,2,6,7,8} do sleeve(grade,"guide-elbow",i) end
    for _,i in ipairs{0,2} do sleeve(grade,"light-riser",i) end
    for _,i in ipairs{1,3} do sleeve(grade,"glass-riser",i) end
  elseif field=="splitter" then
    -- The mirror rotates inside a fixed housing. Fit the unbroken rings
    -- from the bridge's east face to the metal barrel below the lens.
    for _,d in ipairs{"north","east","south","west"} do
      local layers=e.sprites[d].layers
      local rings=collar(layers[1],"light-bridge",grade)
      rings.x,rings.y,rings.width,rings.height=224,61,32,24
      -- Leave the painted side braces and the lens clear.
      rings.scale=.4
      rings.shift={0,layers[1].shift[2]+30/64}
      table.insert(layers,2,rings)
    end
  else
    for _,d in ipairs{"north","east","south","west"} do
      local layers=e.sprites[d].layers
      table.insert(layers,2,collar(layers[1],"light-bridge",grade))
    end
  end
end

local function register(kind,field,hp)
  local base=data.raw[kind][grades[1][field]]
  for n,grade in ipairs(grades) do
    local name=grade[field]
    local e=n==1 and base or table.deepcopy(base)
    local item=assert(data.raw.item[name],"Missing optical hardware item "..name)
    e.name=name
    e.localised_description=labels.hardware(grade,field)
    item.localised_description=e.localised_description
    e.minable.result=name
    e.fast_replaceable_group=grades[1][field]
    e.next_upgrade=grades[n+1] and grades[n+1][field] or nil
    e.max_health=hp[n]
    if n>1 then
      e.icon,e.icon_size,e.icons=item.icon,item.icon_size,item.icons
      -- Retain the shared live demonstration, but describe this grade.
      local description={"",e.localised_description}
      if field=="splitter" then
        e.factoriopedia_simulation.update=('vitrea_lesson("divert",true,"%s")'):format(name)
      else
        description[#description+1]="\n"
        description[#description+1]={"vitrea-manifest."..(field=="guide" and "grades" or "span"),tostring(grade.cost)}
      end
      description[#description+1]={"vitrea-manifest.practice"}
      e.factoriopedia_description=description
      mark(e,grade,field)
      data:extend{e}
    end
  end
end

register("simple-entity-with-owner","guide",{100,125,150,175})
register("constant-combinator","bridge",{170,210,250,290})
register("constant-combinator","splitter",{180,225,270,315})
