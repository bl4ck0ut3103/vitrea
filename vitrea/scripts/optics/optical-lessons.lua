-- Hands-on exercises are local to the open window. No temporary surfaces,
-- actors, energy or inventory changes are needed in the player's factory.
local budget=require("scripts.optics.light-budget")
local grades=require("shared.fibre-grades")
local pump=require("scripts.optics.converter-power")
local spectral=require("scripts.world.fissures")
local L={}
local amber,teal,muted={1,.72,.36},{.58,.96,.78},{.78,.81,.85}
local topics={"light-guide","light-bridge","wavelength-converter","optical-switch","beam-splitter","light-guide"}
-- Start the splitter exercise one tile beyond the receiver threshold.
local split_limit=budget.measure(600,0,0,true).limit
local function setup(s)
  if not s.lesson then s.lesson=1 end
  if not s.exercise then
    s.exercise={nm=400,distance=s.lesson==5 and split_limit+1 or 13,bends=0,split=false,channels={},input=50,output=550,
      front=50,back=50,automatic=false,charge=81,manual="a",signal=0}
  end
  return s.exercise
end
function L.mixed(front,back)
  local cost=20*grades.by_purity[front].cost+40*grades.by_purity[back].cost
  local low=budget.measure(550,60,0,false,cost,grades.by_purity[50].cost)
  local high=budget.measure(550,60,0,false,cost,grades.by_purity[100].cost)
  return low,high
end
function L.choose(charge,manual)
  if charge==nil then return manual end
  if charge<20 then return 0 end
  if charge<40 then return 550 end
  if charge<60 then return 500 end
  if charge<=80 then return 450 end
  return 400
end
function L.act(p,state,a,value,e)
  local z=setup(state)
  if a=="topic" then
    state.lesson=e.selected_index
    if state.lesson==2 then z.distance=13
    elseif state.lesson==5 then z.distance,z.bends=split_limit+1,0 end
  elseif a=="reset" then state.exercise=nil
  elseif a=="fact" then
    local obj=prototypes.entity["vitrea-"..topics[state.lesson]]
    if obj then p.open_factoriopedia_gui(obj) end
    return false
  elseif a=="segment" then z.channels[value]=not z.channels[value]
  elseif a=="auto" then z.automatic=not z.automatic
  elseif a=="split" then z.split=not z.split
  elseif a=="nm" or a=="output" or a=="distance" or a=="bends" or a=="input" or a=="manual" or
         a=="front" or a=="back" or a=="charge" or a=="signal" then z[a]=value
  else return false end
  return true
end
function L.draw(p,state,box,w,ui)
  local z=setup(state)
  local function line(key,color,...) return ui.label(box,ui.loc(key,...),w,color) end
  local function choices(key,values)
    local f
    for i,v in ipairs(values) do
      if (i-1)%math.max(1,math.floor(w/70))==0 then f=ui.top(box) end
      local item=f.add{type="button",caption=tostring(v),tags={vitrea_manifest=key,value=v},
        style=z[key]==v and "confirm_button" or "button"}
      item.style.width=64
      item.style.left_padding=4
      item.style.right_padding=4
    end
  end
  local head=ui.top(box)
  local options={}
  for i=1,#topics do options[i]=ui.loc("lesson"..i) end
  ui.select(head,"topic",options,state.lesson,math.max(172,w-150))
  ui.button(head,"reset","reset")
  local n=state.lesson
  if n==5 then line("task5",amber,split_limit+1)
  else line("task"..n,amber) end
  if n==1 then
    local grid=box.add{type="table",column_count=5}
    grid.style.horizontal_spacing=2
    grid.style.vertical_spacing=2
    local spots={[4]="light-collector",[14]="glassworks",[11]="light-collector"}
    local required={[9]=true,[12]=true,[13]=true}
    local errors=0
    for i=1,15 do
      local fixed=spots[i]
      local placed=z.channels[i]
      local icon=fixed or (placed and "light-guide")
      local b=grid.add{type="sprite-button",sprite=icon and "item/vitrea-"..icon or nil,
        tooltip=ui.loc(fixed or (placed and "remove" or "add")),tags={vitrea_manifest="segment",value=i}}
      b.style.width=42
      b.style.height=42
      if fixed then b.ignored_by_interaction=true
      elseif placed and not required[i] then errors=errors+1 end
    end
    local north,west=z.channels[9],z.channels[12] and z.channels[13]
    if north and west then line("connected",teal)
    elseif north or west then
      local nm=north and 550 or 600
      line("one-connected",teal,nm,spectral.signed(spectral.bands[nm].bonus))
    else line("gap",amber) end
    if errors>0 then line("stray",amber) end
    line("guide-note",muted)
  elseif n==2 then
    choices("nm",{400,450,500,550,600,650,700})
    line("centres",muted)
    choices("distance",{12,13,16,32,48,54,512})
    line("elbows",muted)
    choices("bends",{0,1,2,4})
    ui.button(box,"fork","split",nil,z.split)
    local leg=budget.measure(z.nm,z.distance,z.bends,z.split)
    local solved=z.nm==450 and z.distance==13 and leg.usable
    line("readout",leg.usable and teal or amber,leg.range,leg.left,string.format("%.3f",leg.power*100),spectral.signed(leg.bonus))
    line(leg.beyond and "far" or leg.weak and "dim" or solved and "range-ok" or "range-change",solved and teal or amber)
  elseif n==3 then
    choices("output",{400,450,500,550,600,650,700})
    line("strength",muted)
    choices("input",{20,29,30,50,80,100})
    local out=z.automatic and L.choose(z.charge,z.output) or z.output
    if out==0 then line("shutdown",amber)
    else
      local mw=pump.demand(600,out,z.input/100,pump.level(p.force))
      local b=spectral.bands[out]
      line("converted",teal,out,b.range,spectral.signed(b.bonus),string.format("%.1f",mw))
      if z.input<30 then line("surcharge",amber) end
      if out==450 and z.input==50 then line("converter-ok",teal) end
    end
    ui.button(box,"automate","auto",nil,z.automatic)
    if z.automatic then
      line("charge",muted)
      choices("charge",{0,19,20,40,60,80,81})
    end
    line("automation",muted)
  elseif n==4 then
    local f=ui.top(box)
    ui.button(f,"path-a","manual","a",z.manual=="a")
    ui.button(f,"path-b","manual","b",z.manual=="b")
    line("switch-input",muted)
    choices("signal",{-1,0,1})
    local selected=z.signal==0 and z.manual or z.signal>0 and "b" or "a"
    line("route-"..selected,teal)
    line(z.signal==1 and z.manual=="a" and "switch-ok" or "switch-rule",muted)
  elseif n==5 then
    choices("distance",{12,32,48,split_limit,split_limit+1})
    line("elbows",muted)
    choices("bends",{0,1,2,4})
    local leg=budget.measure(600,z.distance,z.bends,true)
    line("two-legs",leg.usable and teal or amber,string.format("%.3f",100*leg.power))
    line(leg.weak and "dim" or "branches",leg.usable and teal or amber)
    line("split-note",muted)
  else
    line("first-grade",muted)
    choices("front",{50,75,95,100})
    line("second-grade",muted)
    choices("back",{50,75,95,100})
    local a,b=L.mixed(z.front,z.back)
    line("points",a.usable and teal or amber,a.cost,string.format("%.2f",a.cost/grades.unit),string.format("%.2f",a.power*100))
    if a.usable then
      line("spare",teal,a.left,b.left)
      if z.front==50 and z.back==100 then line("fibre-ok",teal) end
    else line("far",amber) end
    line("purity-note",muted)
  end
  ui.button(box,"fact","fact")
end
return L
