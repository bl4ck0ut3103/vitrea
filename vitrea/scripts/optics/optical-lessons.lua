-- Hands-on exercises are local to the open window. No temporary surfaces,
-- actors, energy or inventory changes are needed in the player's factory.
local budget=require("scripts.optics.light-budget")
local grades=require("shared.fibre-grades")
local pump=require("scripts.optics.converter-power")
local spectral=require("scripts.world.fissures")
local L={}
local amber,teal,muted={1,.72,.36},{.58,.96,.78},{.78,.81,.85}
local topics={"light-guide","light-bridge","wavelength-converter","optical-switch","beam-splitter","light-guide"}
-- At 500 tiles the 700 nm line is in range, but the first splitter leaves
-- both receivers below 30%. A single upgrade restores both branches.
local split_distance=500
local function setup(s)
  if not s.lesson then s.lesson=1 end
  if not s.exercise then
    s.exercise={nm=400,distance=s.lesson==5 and split_distance or 13,bends=0,split=false,channels={},input=50,output=550,
      front=50,back=50,automatic=false,charge=81,manual="a",signal=0}
  end
  s.exercise.splitter=s.exercise.splitter or 50
  s.exercise.outputs=s.exercise.outputs or 2
  s.exercise.amp_input=s.exercise.amp_input or 100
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
    elseif state.lesson==5 then
      z.distance,z.bends,z.splitter=split_distance,0,50
      z.outputs,z.amp,z.amp_input=2,false,100
    end
  elseif a=="reset" then state.exercise=nil
  elseif a=="fact" then
    local name=state.lesson==5 and grades.by_purity[z.splitter].splitter or "vitrea-"..topics[state.lesson]
    if state.lesson==5 and z.amp then name="vitrea-amplifying-splitter" end
    local obj=prototypes.entity[name]
    if obj then p.open_factoriopedia_gui(obj) end
    return false
  elseif a=="segment" then z.channels[value]=not z.channels[value]
  elseif a=="auto" then z.automatic=not z.automatic
  elseif a=="split" then z.split=not z.split
  elseif a=="splitter" and grades.by_purity[value] then z.splitter=value
  elseif a=="amp" then z.amp=not z.amp
  elseif a=="outputs" and (value==1 or value==2 or value==3) then z.outputs=value
  elseif a=="amp_input" then z.amp_input=value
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
  if n==5 and z.amp then line("task-amp",amber)
  elseif n==5 then line("task5",amber,split_distance)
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
    ui.button(box,"amp-mode","amp",nil,z.amp)
    line("outputs",muted)
    choices("outputs",{1,2,3})
    if z.amp then
      line("strength",muted)
      choices("amp_input",{20,29,30,50,80,100})
      local mw=pump.amplifier(z.amp_input/100,pump.level(p.force),z.outputs)
      line("amp-load",z.amp_input<30 and amber or teal,
        string.format("%.0f",pump.factor(z.outputs)*100),string.format("%.1f",mw))
      if z.amp_input<30 then line("surcharge",amber) end
      line("amp-help",muted)
    else
      line("split-grade",muted)
      choices("splitter",{50,75,95,100})
      local share=grades.split_share(z.splitter,z.outputs)
      line("split-note",muted,string.format("%.0f",100*share),string.format("%.1f",80*share))
      line("centres",muted)
      choices("distance",{48,192,480,split_distance,512})
      line("elbows",muted)
      choices("bends",{0,1,2,4})
      local leg=budget.measure(700,z.distance,z.bends,share)
      line("receiver-strength",leg.usable and teal or amber,string.format("%.3f",100*leg.power))
      line(leg.beyond and "far" or leg.weak and "dim" or "branches",leg.usable and teal or amber)
    end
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
