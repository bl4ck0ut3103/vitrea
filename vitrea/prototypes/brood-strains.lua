-- Native attacks, movement and turret state machines. Runtime only chooses
-- the species, age and commands of the animals leaving each colony.
local art="__vitrea-graphics-1__/graphics/brood/"
local function icon(slug) return "__vitrea__/icons/"..slug..".png" end
local function call(key,volume,pair,cap,tier)
  local a={category="enemy",audible_distance_modifier=.65,variations={}}
  for i=1,pair and 2 or 1 do
    local suffix=pair and "-"..i or ""
    local take={filename="__vitrea__/sound/brood/"..key..suffix..".ogg",volume=volume}
    if pair then
      local f=1-.085*((tier or 1)-1)
      take.min_speed,take.max_speed=.955*f,1.045*f
    end
    a.variations[i]=take
  end
  if cap then a.aggregation={max_count=cap,remove=true,count_already_playing=true} end
  return a
end
local prefixes={"","medium-","big-","behemoth-"}
local function box(x,y) return {{-x,-y},{x,y}} end

-- All 16 bearings start at north, clockwise. The studios render half-size
-- masks from the same camera. Shadow projection is 25% wider than beauty.
local function skin(slug,px,width,z,shadow)
  local factor=width/(32*5.6)
  local function motion(state,n,rate,single)
    local file=art..slug.."-"..state
    local body={filename=file..".png",size=px,scale=width/px,usage="enemy",
      line_length=n,frame_count=n,direction_count=not single and 16 or nil,
      animation_speed=rate,shift={0,-z*.669130606*factor}}
    local shade=table.deepcopy(body)
    shade.filename,shade.size,shade.scale=file.."-shadow.png",px/2,2.5*width/px
    shade.shift,shade.draw_as_shadow={shadow*factor,0},true
    local layers={shade,body}
    if state~="fall" then
      local emit=table.deepcopy(body)
      emit.filename,emit.size,emit.scale=file.."-glow.png",px/2,2*width/px
      emit.draw_as_glow=true
      layers[3]=emit
    end
    return {layers=layers}
  end
  return motion
end
local function remains(parent,motion,quick)
  parent.corpse=parent.name.."-corpse"
  data:extend{{type="corpse",name=parent.corpse,icon=parent.icon,icon_size=64,
    flags={"placeable-neutral","placeable-off-grid","building-direction-8-way","not-repairable","not-on-map"},
    hidden_in_factoriopedia=true,selectable_in_game=false,subgroup="corpses",
    animation=motion("fall",10,1),dying_speed=quick and .055 or .033,
    final_render_layer="lower-object-above-shadow",time_before_removed=quick and 110 or 600}}
end

data:extend{{type="explosion",name="vitrea-shard-burst",flags={"not-on-map"},hidden=true,height=.48,
  animations={{filename=art.."shard-burst.png",size=192,scale=.5,frame_count=24,line_length=6,animation_speed=.8}},
  sound=call("shard-hit",.43,true,2)}}

data:extend{{type="explosion",name="vitrea-shard-fracture",flags={"not-on-map"},hidden=true,height=.48,
  animations={{filename="__vitrea__/graphics/ballistics/shard-fracture.png",
    size=112,scale=.5,frame_count=20,line_length=5,animation_speed=1}},
  sound=call("shard-click",.28,false,2)}}

local function shoot(i,damage,s,worm)
  -- Existing projectiles store the old range in the save. Retire those
  -- ephemeral prototypes so old shots cannot outlive the new limit.
  local id="vitrea-"..prefixes[i]..(worm and "crystal-worm-shot" or "shard-thrower-shot")
  local range=worm and 16+6*i or 10+2*i
  local splash=worm and i>=3 and (i==3 and 10 or 18)
  local direct={type="direct",action_delivery={type="instant",target_effects={
    {type="script",effect_id=splash and "vitrea-shard-heavy" or "vitrea-shard-contact"},
    {type="damage",damage={amount=damage-(splash or 0),type="physical"}}
  }}}
  local action={direct}
  -- The engine runs area actions at max_range even without a hit. Retain
  -- its exact collision and force filters but gate the damage on contact.
  if splash then
    -- Both hits on the primary target remain native so its resistances
    -- and the other worms' overkill estimates still see both amounts.
    direct.action_delivery.target_effects[3]={type="damage",damage={type="physical",amount=splash}}
    action[2]={type="area",radius=1.35,force="enemy",
      action_delivery={type="instant",target_effects={type="script",effect_id="vitrea-shard-splash-"..splash}}}
    action[3]={type="direct",action_delivery={type="instant",
      target_effects={type="script",effect_id="vitrea-shard-end"}}}
  end
  local pscale=(worm and .65 or .5)*s
  data:extend{{type="projectile",name=id,flags={"not-on-map"},hidden=true,
    localised_name={"entity-name.vitrea-crystal-shard"},acceleration=0,height=.48,rotatable=true,
    animation={filename=art.."shard-flight.png",size=128,scale=pscale,direction_count=1,
      frame_count=16,line_length=4,animation_speed=.55,priority="high"},
    shadow={filename=art.."shard-shadow.png",size=128,scale=pscale,direction_count=1,draw_as_shadow=true},
    action=action}}
  local muzzle={}
  for k=0,15 do
    local a=k*math.pi/8
    -- The projectile has its own fixed height. Offset the mouth once, then
    -- project its forward reach from the same 48 degree camera as the rig.
    local reach=(worm and 1.16 or .97)*s
    local lift=(worm and 1.48 or .42)*s-.48
    muzzle[k+1]={k/16,{reach*math.sin(a),-lift-.743145*reach*math.cos(a)}}
  end
  return {type="projectile",ammo_category="biological",cooldown=worm and 144 or 150,
    cooldown_deviation=.15,warmup=worm and 0 or 30,range=range,
    min_attack_distance=not worm and 6+2*i or nil,range_mode="bounding-box-to-bounding-box",
    projectile_creation_parameters=muzzle,apply_projection_to_projectile_creation_position=false,
    use_shooter_direction=true,ammo_type={target_type="entity",action={type="direct",action_delivery={
      type="projectile",projectile=id,starting_speed=worm and .42 or .338,max_range=5*range,
      source_effects={{type="play-sound",sound=call(worm and "worm-attack" or "thrower-attack",worm and .58 or .50,true,2,i)}}
    }}}}
end

local function walker(base,slug,hp,speed,stride,motion)
  local u=table.deepcopy(data.raw.unit[base])
  u.name,u.max_health,u.movement_speed="vitrea-"..slug,hp,speed
  u.factoriopedia_simulation,u.buildable_entities=nil,nil
  u.damaged_trigger_effect,u.dying_explosion=nil,nil
  u.icon,u.icon_size,u.icons=icon(slug),64,nil
  u.ai_settings.allow_try_return_to_spawner=false
  u.absorptions_to_join_attack={}
  u.max_pursue_distance=145
  u.healing_per_tick=0
  u.run_animation=motion("run",16,1)
  u.distance_per_frame=stride
  u.alternative_attacking_frame_sequence=nil
  u.water_reflection,u.walking_sound,u.running_sound_animation_positions=nil,nil,nil
  u.trigger_target_mask={"common","ground-unit","vitrea-brood"}
  return u
end
local function bite(u,damage,interval)
  u.attack_parameters.cooldown=interval
  -- The donor's melee attack may have been replaced or split into several effects.
  u.attack_parameters.ammo_type={target_type="entity",action={type="direct",
    action_delivery={type="instant",target_effects={
      type="damage",damage={type="physical",amount=damage}
    }}}}
end
local families={
  {slug="shard-runner",base="small-biter",voice="runner",px=112,width=64,
    hp={10,35,120,450},damage={2,6,15,35},scales={1,1.21,1.46,1.78},hit=.16,speed=.28,stride=.145},
  {slug="shard-thrower",base="small-spitter",voice="thrower",px=144,width=88,
    hp={15,45,140,400},damage={8,16,28,50},scales={1,1.18,1.39,1.63},hit=.21,speed=.16,stride=.115},
  {slug="mirrorback",base="big-biter",voice="mirrorback",px=168,width=112,
    hp={150,450,1200,3000},damage={15,30,55,100},scales={1,1.15,1.32,1.53},hit=.36,speed=.125,stride=.129}
}
for _,f in ipairs(families) do
  for i,s in ipairs(f.scales) do
    local slug=prefixes[i]..f.slug
    local motion=skin(slug,f.px+8*(i-1),f.width*s,.751,.552)
    local u=walker(f.base,slug,f.hp[i],f.speed,f.stride*s,motion)
    local runner=f.voice=="runner"
    local hit=f.hit*s
    u.collision_box=box(hit,hit)
    u.selection_box=box(hit*2.7,hit*2.7)
    if f.voice=="thrower" then
      u.attack_parameters=shoot(i,f.damage[i],s,false)
      u.attack_parameters.animation=motion("attack",12,.2)
    else
      bite(u,f.damage[i],runner and 60 or 72)
      local a=u.attack_parameters
      a.range=a.range+.16*(i-1)
      a.animation=motion("attack",12,.4)
      a.sound=call(f.voice.."-attack",runner and .20 or .48,true,2,i)
    end
    u.working_sound={sound=call("swarm",runner and .15 or .10),
      max_sounds_per_prototype=runner and 2 or 1,fade_in_ticks=13,fade_out_ticks=16}
    u.dying_sound=call(f.voice.."-death",runner and .19 or .5,true,2,i)
    remains(u,motion,runner)
    data:extend{u}
  end
end

for i,s in ipairs{1,1.19,1.42,1.65} do
  local hp={180,500,1200,2800}
  local slug=prefixes[i].."crystal-worm"
  local attack=shoot(i,({20,45,90,160})[i],s,true)
  local motion=skin(slug,144+16*(i-1),144*s,1.41,1.04)
  local fold=motion("rise",12,1)
  for _,layer in ipairs(fold.layers) do layer.run_mode="backward" end
  local root=art..slug.."-root"
  local turret={type="turret",name="vitrea-"..slug,icon=icon(slug),icon_size=64,subgroup="enemies",
    flags={"placeable-enemy","placeable-off-grid","not-repairable"},
    max_health=hp[i],collision_box=box(.78*s,.69*s),selection_box=box(1.05*s,1.05*s),
    graphics_set={},trigger_target_mask={"common","vitrea-brood"},
    shooting_cursor_size=3,rotation_speed=.035,prepare_range=attack.range+4,random_animation_offset=true,
    call_for_help_radius=16,allow_turning_when_starting_attack=true,
    integration={layers={
      {filename=root.."-shadow.png",size=112,scale=180*s/112,draw_as_shadow=true,shift={.552*144*s/179.2,0}},
      {filename=root..".png",size=224,scale=144*s/224,shift={0,-.5025*144*s/179.2}}
    }},
    folded_animation=motion("folded",8,1),folded_speed=1/96,folded_animation_is_stateless=true,
    preparing_animation=motion("rise",12,1),preparing_speed=1/42,
    prepared_animation=motion("ready",8,1),prepared_speed=1/54,
    starting_attack_animation=motion("charge",8,1),starting_attack_speed=1/24,
    attacking_animation=motion("fire",8,1),attacking_speed=1/24,
    folding_animation=fold,folding_speed=1/48,
    preparing_sound=call("worm-rise",.46,true,2,i),
    dying_sound=call("worm-death",.62,true,2,i),
    dying_explosion="vitrea-shard-burst",attack_parameters=attack}
  remains(turret,motion,false)
  data.raw.corpse[turret.corpse].ground_patch={table.deepcopy(turret.integration)}
  data:extend{turret}
end

-- A harmless dummy attack is required by UnitPrototype. The expansion
-- controller directs carriers with distraction disabled.
local motion=skin("brood-carrier",208,145.6,.942,.694)
local carrier=walker("big-biter","brood-carrier",800,.095,.169,motion)
carrier.collision_box=box(.47,.47)
carrier.selection_box=box(1.36,1.36)
carrier.working_sound={sound=call("carrier-walk",.29),max_sounds_per_prototype=2,fade_in_ticks=9,fade_out_ticks=16}
carrier.dying_sound=call("carrier-death",.63,true,2)
carrier.attack_parameters.sound=nil
carrier.attack_parameters.range=.1
carrier.attack_parameters.animation=motion("run",16,.12)
bite(carrier,0,180)
remains(carrier,motion,false)
local burrow=motion("burrow",24,.2,true)
burrow.type,burrow.name="animation","vitrea-carrier-burrow"
local dig=call("carrier-dig",.56,false,2)
dig.type,dig.name="sound","vitrea-carrier-dig"
data:extend{carrier,burrow,dig}

-- The director draws the active strips on the living colony. Keep the
-- shaded ground contact independent of the animated egg chambers.
for _,asset in ipairs{"nest","thrower-nest"} do
  local slug=asset=="nest" and "brood-nest" or asset
  local nest={type="simple-entity-with-force",name="vitrea-"..slug,icon=icon(slug),icon_size=64,
    flags={"placeable-enemy","not-repairable","placeable-off-grid"},
    max_health=3500,is_military_target=true,subgroup="enemies",trigger_target_mask={"common","vitrea-brood"},
    collision_box=box(2.2,2.2),selection_box=box(2.5,2.5),
    map_color={r=240,g=60,b=114},enemy_map_color={r=240,g=60,b=114},
    -- The high trumpets cast a wider shadow than the runner's ribbed sac.
    picture={filename=art..asset.."-shadow.png",width=512,height=384,
      scale=asset=="thrower-nest" and .6 or .5,shift={1,-.35},draw_as_shadow=true},
    working_sound={sound=call(asset.."-breath",.31),max_sounds_per_prototype=2,fade_in_ticks=28,fade_out_ticks=15},
    dying_sound=call(asset.."-death",.65,false,2),dying_explosion="vitrea-shard-burst"}
  local open=call(asset.."-open",.59,false,2)
  open.type,open.name="sound","vitrea-"..asset.."-opening"
  data:extend{nest,open}
  for _,mode in ipairs{"idle","open"} do
    local stem=asset.."-"..mode
    local span=asset=="thrower-nest" and 6.8 or 6
    local a={filename=art..stem..".png",size=384,shift={0,asset=="thrower-nest" and -.88 or -.35},scale=span/12,
      frame_count=24,line_length=6,animation_speed=mode=="open" and .2 or .08}
    local glow=table.deepcopy(a)
    glow.filename,glow.size,glow.scale,glow.draw_as_glow=art..stem.."-glow.png",192,span/6,true
    data:extend{{type="animation",name="vitrea-"..stem,layers={a,glow}}}
  end
end
