-- Native bullet slots, reload and ammunition consumption. The script sees one
-- shot per trigger and accounts for penetration, so there is no second hit from
-- the ordinary magazine fallback in data-final-fixes.
local quartz="vitrea-quartz-sabot-magazine"
local crystal="vitrea-crystal-lance-magazine"
local red="piercing-rounds-magazine"
local function item(name,amount)
  return {type="item",name=name,amount=amount}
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
  round.default_import_location="vitrea"
  round.ammo_type={
    target_type="entity",
    action={type="direct",action_delivery={
      type="instant",
      source_effects={type="create-explosion",entity_name="explosion-gunshot",only_when_visible=true},
      target_effects={{type="script",effect_id="vitrea-round-"..key}}
    }}
  }
  progress.type="technology"
  progress.name=id
  progress.icon="__vitrea__/graphics/technology/"..slug:gsub("%-magazine$","")..".png"
  progress.icon_size=512
  progress.effects={{type="unlock-recipe",recipe=id}}
  local asset="__vitrea__/graphics/ballistics/"..key
  data:extend{
    round,
    {type="recipe",name=id,enabled=false,categories={"crafting"},
      energy_required=seconds,ingredients=ingredients,results={item(id,count)},
      allow_quality=true,allow_productivity=false,maximum_productivity=0},
    progress,
    {type="sprite",name="vitrea-round-"..key,filename=asset..".png",width=40,height=112,
      scale=.5,draw_as_glow=true},
    {type="animation",name="vitrea-round-"..key.."-impact",filename=asset.."-impact.png",
      size=64,scale=.5,frame_count=10,line_length=10,draw_as_glow=true}
  }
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
