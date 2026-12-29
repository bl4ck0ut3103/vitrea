-- A repeatable expedition loadout. Read the selected hub only. Each line
-- reserves its share once, including items consumed inside other recipes.
local B={}
local grades=require("shared.fibre-grades")
local start=require("shared.compact-start")
local planet=require("scripts.world.planet")
local red,green,blue,white="automation-science-pack","logistic-science-pack","chemical-science-pack","space-science-pack"
B.packs={red,green,blue,white}
local sources={auto=true,carbon=true,sulfur=true,acid=true,["local"]=true}
local function contents(hub)
  local stock,placed={},{}
  local inv=hub.get_inventory(defines.inventory.hub_main)
  for _,s in pairs(inv.get_contents()) do
    local pool=s.quality=="normal" and stock or placed
    pool[s.name]=(pool[s.name] or 0)+s.count
  end
  return stock,placed
end

-- Trigger technologies are objectives, never laboratory costs. Count shared
-- prerequisites once, and honour both active and paused research progress.
local function forecast(f,r)
  local seen={}
  local function add(name,bill)
    local t=f.technologies[name]
    if not t or t.researched or seen[name] then return end
    seen[name]=true
    for id in pairs(t.prerequisites) do add(id,bill) end
    local trigger=t.prototype.research_trigger
    local n=0
    if not trigger then
      local progress=f.current_research==t and f.research_progress or t.saved_progress or 0
      n=math.ceil(t.research_unit_count*(1-progress)-.000001)
      for _,it in pairs(t.research_unit_ingredients) do bill[it.name]=(bill[it.name] or 0)+it.amount*n end
    end
    r.pending[#r.pending+1]={name=name,units=n,trigger=trigger~=nil,military=bill==r.extra}
  end
  -- Travel must already be possible on departure. Its upstream science is
  -- deliberately separated from the four packs to carry for the colony.
  seen["planet-discovery-vitrea"]=true
  for _,id in ipairs{"big-mining-drill","planet-discovery-vitrea"} do
    if f.technologies[id] and not f.technologies[id].researched then r.locks[#r.locks+1]=id end
  end
  if r.stage>=2 then add("vitrea-optical-processing",r.study) end
  if r.stage>=3 then add("vitrea-photothermal-compression",r.study) add("vitrea-crystal-excavator",r.study) end
  if r.stage>=4 then add("vitrea-optical-science-pack",r.study) end
  if r.stage>=5 then add("rocket-silo",r.study) end
  if r.stage>=2 then add("vitrea-quartz-sabot-magazine",r.extra) end
end
local v="vitrea-"
function B.audit(platform,stage,source,military)
  if not (platform and platform.valid and platform.scheduled_for_deletion==0 and platform.hub and platform.hub.valid) then return nil end
  local stock,extra=contents(platform.hub)
  local f=platform.force
  local port=platform.space_location
  local r={stage=math.min(5,math.max(1,stage or 5)),source=sources[source] and source or "auto",
    stock=stock,pending={},locks={},need={},rows={},short={},study={},extra={},local_glass=0,
    port=port and port.name,requirements=0,shortages=0,military=military or false}
  r.route=r.port=="vulcanus" or r.port=="gleba"
  forecast(f,r)
  local upgrades={}
  local function put(name,n,can_place)
    if n<=0 then return end
    if not r.need[name] then r.rows[#r.rows+1]=name end
    r.need[name]=(r.need[name] or 0)+n
    if can_place then upgrades[name]=(upgrades[name] or 0)+n end
  end
  local function available(name)
    -- Reserve higher qualities for placement first, never for a normal recipe.
    return (stock[name] or 0)+math.min(upgrades[name] or 0,extra[name] or 0)
  end
  local function provision(id,n)
    for _,it in pairs(f.recipes[id].ingredients) do
      if it.name==v.."glass" then r.local_glass=r.local_glass+n*it.amount
      elseif it.name==v.."thermal-matrix" or it.name==v.."light-collector" then
        local count=n*it.amount
        local spare=math.max(0,available(it.name)-(r.need[it.name] or 0))
        local supplied=math.min(spare,count)
        put(it.name,supplied)
        if supplied<count then provision(it.name,count-supplied) end
      elseif it.name~=v.."prism-core" and it.type=="item" then
        put(it.name,it.amount*n)
      end
    end
  end
  local function machine(name,count)
    -- Accept finished machines, including higher quality, in lieu of their
    -- normal-quality crafting ingredients. Never spend the same unit twice.
    local spare=math.max(0,(stock[name] or 0)+(extra[name] or 0)-(r.need[name] or 0))
    local supplied=math.min(spare,count)
    put(name,supplied,true)
    if supplied<count then provision(name,count-supplied) end
  end
  local function compatible(one,two,n)
    local k=math.min(n,(stock[two] or 0)+(extra[two] or 0))
    put(two,k,true)
    put(one,n-k,true)
  end
  -- Power, pipes and defence are a proven kit, not mandatory placement
  -- rules. The two launches section assumes one cargo and one crew rocket.
  put("big-mining-drill",1,true)
  put("electric-furnace",5,true)
  put("steel-chest",1,true)
  put("substation",60,true)
  put("solar-panel",224,true)
  put("accumulator",208,true)
  put("gun-turret",24,true)
  put("piercing-rounds-magazine",576)
  if r.stage>=2 then
    put("cargo-landing-pad",1,true)
    compatible("assembling-machine-2","assembling-machine-3",6)
    put("chemical-plant",1,true)
    put("offshore-pump",1,true)
    put("pipe",r.stage>=3 and 360 or 325,true)
    machine(v.."glassworks",1)
    -- One placed collector supplies every Glassworks recipe. The boiler's
    -- own recipe still reserves a separate collector in provision() below.
    machine(v.."light-collector",1)
    -- Finished guides of any purity and quality can cover a starter tile.
    -- Fibre remains a recipe input. Count only normal rolls of an unlocked
    -- tier (basic assembly becomes available during optical processing).
    local surface=planet.surface()
    local layout=start.layout(surface and surface.map_gen_settings or game.default_map_gen_settings)
    r.guides=start.guide_count(layout.a,layout.b)
    local missing=r.guides
    for _,grade in ipairs(grades.list) do
      local n=math.min(missing,(stock[grade.guide] or 0)+(extra[grade.guide] or 0))
      put(grade.guide,n,true)
      missing=missing-n
    end
    r.rolls=math.ceil(missing/5)
    r.spare_guides=r.rolls*5-missing
    put("iron-plate",2*r.rolls)
    local blank=r.rolls
    for _,grade in ipairs(grades.list) do
      if grade.purity==50 or f.recipes[grade.guide].enabled then
        local reel=grade.prefix.."glass-fibre"
        local n=math.min(blank,stock[reel] or 0)
        put(reel,n)
        blank=blank-n
      end
    end
    -- The first guides supply the Glassworks itself. A plain assembler
    -- uses one glass per missing spool, even with a finished shop on board.
    r.draw=blank
    r.local_glass=r.local_glass+blank
    r.optics_glass=r.local_glass
    r.trigger=not f.technologies[v.."glassworks"].researched
    -- Glass smelted for the research trigger can be spent on the layout.
    r.optics_actual=r.trigger and math.max(50,r.optics_glass) or r.optics_glass
  end
  if r.stage>=3 then
    machine(v.."light-boiler",1)
    machine(v.."diamond-press",1)
    machine(v.."crystal-excavator",1)
    put("tungsten-plate",5)
    if r.source=="auto" then
      r.source=(stock.carbon or 0)>=250 and "carbon" or
        (stock["sulfuric-acid-barrel"] or 0)>=100 and "acid" or
        (stock.sulfur or 0)>=500 and "sulfur" or "local"
    end
    if r.source=="carbon" then put("carbon",250)
    elseif r.source=="acid" then put("sulfuric-acid-barrel",100)
    else
      if r.source=="sulfur" then put("sulfur",500) end
      put("iron-plate",100)
    end
  end
  if r.stage>=4 then provision(v.."optical-science-pack",1) end
  if r.stage>=5 then
    machine("rocket-silo",1)
    provision("rocket-part",2*prototypes.entity["rocket-silo"].rocket_parts_required)
  end
  local bill={}
  for n,a in pairs(r.study) do bill[n]=a end
  if military then for n,a in pairs(r.extra) do bill[n]=(bill[n] or 0)+a end end
  if next(bill) then put("lab",25,true) end
  for _,n in ipairs(B.packs) do put(n,bill[n] or 0) bill[n]=nil end
  for n,a in pairs(bill) do put(n,a) end
  for _,name in ipairs(r.rows) do
    local n=r.need[name]
    stock[name]=available(name)
    r.short[name]=math.max(0,n-stock[name])
    r.requirements=r.requirements+1
    if r.short[name]>0 then r.shortages=r.shortages+1 end
  end
  r.ready=r.route and #r.locks==0 and r.shortages==0
  return r
end
return B
