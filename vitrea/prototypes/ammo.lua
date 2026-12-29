-- Native weapons handle aim, reloads and consumption. The script handles
-- successive contacts for each round or pellet, including its first hit.
local quartz="vitrea-quartz-sabot-magazine"
local crystal="vitrea-crystal-lance-magazine"
local red="piercing-rounds-magazine"
local function item(name,amount)
  return {type="item",name=name,amount=amount}
end
local function register(round,trace,key,scale,ingredients,count,seconds,progress)
  local id=round.name
  round.default_import_location="vitrea"
  progress.type="technology"
  progress.name=id
  progress.effects={{type="unlock-recipe",recipe=id}}
  local asset="__vitrea__/graphics/ballistics/"..key
  data:extend{
    round,
    {type="recipe",name=id,enabled=false,categories={"crafting"},
      energy_required=seconds,ingredients=ingredients,results={item(id,count)},
      allow_quality=true,allow_productivity=false,maximum_productivity=0},
    progress,
    {type="sprite",name=trace,filename=asset..".png",width=40,height=112,
      scale=scale,draw_as_glow=true},
    {type="animation",name=trace.."-impact",filename=asset.."-impact.png",
      size=64,scale=scale,frame_count=10,line_length=10,draw_as_glow=true}
  }
end
local function magazine(id,key,ingredients,count,seconds,progress)
  local slug=string.sub(id,8)
  local round=table.deepcopy(data.raw.ammo[red])
  round.name=id
  round.icon="__vitrea__/icons/"..slug..".png"
  round.icon_size=64
  round.icons=nil
  round.order="a[basic-clips]-b[piercing-rounds-magazine]-"..(count==1 and "a" or "b")
  round.magazine_size=10
  round.ammo_type={
    target_type="entity",
    action={type="direct",action_delivery={
      type="instant",
      source_effects={type="create-explosion",entity_name="explosion-gunshot",only_when_visible=true},
      target_effects={{type="script",effect_id="vitrea-round-"..key}}
    }}
  }
  progress.icon="__vitrea__/graphics/technology/"..slug:gsub("%-magazine$","")..".png"
  progress.icon_size=512
  register(round,"vitrea-round-"..key,key,.5,ingredients,count,seconds,progress)
end

-- Keep the technology IDs from 0.5.0 so completed research survives an
-- upgrade. Both stages consume lab packs. Three washes supply one grey
-- magazine, but never unlock either recipe on their own.
magazine(quartz,"sabot",{
    item(red,1),item("vitrea-quartz-sand",24),item("vitrea-seed-crystal",3)
  },1,3,{
    prerequisites={"military-2","vitrea-optical-processing"},
    unit={count=100,time=30,ingredients={
      {"automation-science-pack",1},{"logistic-science-pack",1},
      {"chemical-science-pack",1},{"space-science-pack",1}}}
  })
magazine(crystal,"lance",{
    item(quartz,10),item("vitrea-prismatic-crystal",1),
    item("vitrea-quartz-sand",80),item("vitrea-seed-crystal",10),item("steel-plate",2)
  },10,10,{
    prerequisites={quartz,"vitrea-crystal-excavator","military-science-pack"},
    unit={count=250,time=30,ingredients={
      {"automation-science-pack",1},{"logistic-science-pack",1},{"military-science-pack",1},
      {"chemical-science-pack",1},{"space-science-pack",1}}}
  })

local sabot="vitrea-quartz-sabot-shells"
local lance="vitrea-crystal-lance-shells"
local piercing="piercing-shotgun-shell"

-- Both stock shell icons share the same silhouette and brass fittings.
-- Mix their red and teal jackets in place to get silver and violet.
local function shell_icons(first)
  return {
    {icon="__base__/graphics/icons/shotgun-shell.png",icon_size=64},
    {icon="__base__/graphics/icons/piercing-shotgun-shell.png",icon_size=64,
      tint=first and {.52,.57,.72,.65} or {.46,.26,1,.70}}
  }
end
local function shells(id,key,ingredients,count,seconds,prerequisites,cost)
  local first=id==sabot
  local trace="vitrea-pellet-"..key
  local shell=table.deepcopy(data.raw.ammo[piercing])
  shell.name=id
  shell.icon,shell.icon_size,shell.icons=nil,nil,shell_icons(first)
  shell.order="b[shotgun]-"..(first and "c[quartz-sabot]" or "d[crystal-lance]")
  -- Keep the piercing shell's native spread. Each random point starts one
  -- scripted pellet, with no stock projectile left to deal a second hit.
  shell.ammo_type={
    target_type="direction",force_clamp_to_max_range=true,
    action={{type="direct",action_delivery={
      type="instant",
      source_effects={{type="create-explosion",entity_name="explosion-gunshot",
        offsets={{0,-1}},rotate_offsets=true}},
      target_effects={type="nested-result",action={
        type="area",target_entities=false,radius=2.5,repeat_count=18,
        action_delivery={type="instant",target_effects={type="script",effect_id=trace}}
      }}
    }}}
  }
  local icons=shell_icons(first)
  local material=first and "quartz-sand" or "prismatic-crystal"
  icons[3]={icon="__vitrea__/icons/"..material..".png",icon_size=64,
            scale=.78,shift={-37,37},draw_background=true}
  register(shell,trace,key,.25,ingredients,count,seconds,{
    icons=icons,prerequisites=prerequisites,
    unit={count=cost,time=30,ingredients={
      {"automation-science-pack",1},{"logistic-science-pack",1},{"military-science-pack",1},
      {"chemical-science-pack",1},{"space-science-pack",1}}}
  })
end
shells(sabot,"sabot",{
    item(piercing,1),item("vitrea-quartz-sand",24),item("vitrea-seed-crystal",3)
  },1,3,{"military-3","vitrea-optical-processing"},100)
shells(lance,"lance",{
    item(sabot,10),item("vitrea-prismatic-crystal",1),
    item("vitrea-quartz-sand",80),item("vitrea-seed-crystal",10),item("steel-plate",2)
  },10,10,{sabot,"vitrea-crystal-excavator"},250)
