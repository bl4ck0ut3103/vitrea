-- Hands-on exercises are local to the open window. No temporary surfaces,
-- actors, energy or inventory changes are needed in the player's factory.
local budget=require("scripts.optics.light-budget")
local grades=require("shared.fibre-grades")
local pump=require("scripts.optics.converter-power")
local S=require("shared.spectral")
local spectral=require("scripts.world.fissures")
local wavelengths=require("shared.config.wavelengths")
local L={}
local amber,teal,muted={1,.72,.36},{.58,.96,.78},{.78,.81,.85}
local topics={"light-guide","light-bridge","wavelength-converter","optical-switch","beam-splitter","light-guide"}
-- Keep the original exercises with stock settings. A custom spectrum may
-- change the winning band or shorten the longest solvable example.
local function reachable(nm,max_distance,share)
  return math.min(max_distance,budget.measure(nm,0,0,share).limit)
end
local distance=reachable(450,13)
local conversion=reachable(450,16)
local split_distance=reachable(700,500,grades.split_share(50,3))
local mix_front=math.min(20,math.floor(reachable(550,48)*5/12))
local mix_back=2*mix_front
local function fastest(tiles,bends,share)
  local best
  for _,band in ipairs(wavelengths.list) do
    if (not best or band.bonus>best.bonus) and budget.measure(band.nm,tiles,bends,share).usable then
      best=band
    end
  end
  return best and best.nm
end
local function distances(...)
  local seen,choices={},{}
  for _,v in ipairs{...} do
    if not seen[v] then choices[#choices+1],seen[v]=v,true end
  end
  table.sort(choices)
  return choices
end
local bands=wavelengths.bands
local trials=distances(bands[400].range,distance,bands[450].range,bands[500].range,
  bands[550].range,54,bands[700].range)
local routes=distances(bands[550].range,bands[650].range,math.max(8,split_distance-20),
  split_distance,bands[700].range)
local strengths={S.percent-1,S.percent}
for _,example in ipairs{10,50,80,100} do
  if example~=S.percent and example~=S.percent-1 then strengths[#strengths+1]=example end
end
table.sort(strengths)
local function setup(s)
  if not s.lesson then s.lesson=1 end
  if not s.exercise then
    s.exercise={nm=400,distance=s.lesson==5 and split_distance or distance,bends=0,split=false,channels={},input=50,output=550,
      front=50,back=50,automatic=false,charge=81,manual="a",signal=0,junction=true}
  end
  s.exercise.splitter=s.exercise.splitter or 50
  s.exercise.outputs=s.exercise.outputs or 2
  s.exercise.amp_input=s.exercise.amp_input or 100
  return s.exercise
end
function L.mixed(front,back)
  local cost=mix_front*grades.by_purity[front].cost+mix_back*grades.by_purity[back].cost
  local low=budget.measure(550,mix_front+mix_back,0,false,cost,grades.by_purity[50].cost)
  local high=budget.measure(550,mix_front+mix_back,0,false,cost,grades.by_purity[100].cost)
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
-- The two outlets feed squares 9 and 12 on the five-column practice board.
-- A detour can join them even when the west line stops short of the machine.
local function sources_joined(channels)
  if not (channels[9] and channels[12]) then return false end
  local seen={}
  local function visit(i)
    if not channels[i] or seen[i] then return false end
    if i==12 then return true end
    seen[i]=true
    return visit(i-5) or visit(i+5) or (i%5~=1 and visit(i-1)) or (i%5~=0 and visit(i+1))
  end
  return visit(9)
end
function L.act(p,state,a,value,e)
  local z=setup(state)
  if a=="topic" then
    state.lesson=e.selected_index
    if state.lesson==2 then z.distance=distance
    elseif state.lesson==5 then
      z.distance,z.bends,z.splitter=split_distance,0,50
      z.outputs,z.amp,z.amp_input,z.junction=2,false,100,true
    end
  elseif a=="reset" then state.exercise=nil
  elseif a=="fact" then
    local name=state.lesson==5 and grades.by_purity[z.splitter].splitter or "vitrea-"..topics[state.lesson]
    if state.lesson==5 and z.junction then name=grades.by_purity[z.splitter].guide end
    if state.lesson==5 and z.amp then name="vitrea-amplifying-splitter" end
    local obj=prototypes.entity[name]
    if obj then p.open_factoriopedia_gui(obj) end
    return false
  elseif a=="segment" then z.channels[value]=not z.channels[value]
  elseif a=="auto" then z.automatic=not z.automatic
  elseif a=="split" then z.split=not z.split
  elseif a=="splitter" and grades.by_purity[value] then z.splitter=value
  elseif a=="amp" or a=="guide" or a=="beam" then z.amp,z.junction=a=="amp",a=="guide"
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
  if n==5 and z.amp then line("task-amp",amber,S.percent,S.percent-1)
  elseif n==5 then line(z.junction and "task-guide" or "task5",amber,split_distance,S.percent)
  elseif n==2 then line("task2",amber,distance)
  elseif n==3 then line("task3",amber,S.percent,S.percent-1,conversion)
  elseif n==6 then line("task6",amber,mix_front+mix_back,mix_front,mix_back,L.mixed(50,100).left)
  else line("task"..n,amber) end
  if n==1 then
    local grid=box.add{type="table",column_count=5}
    grid.style.horizontal_spacing=2
    grid.style.vertical_spacing=2
    local spots={[4]="light-collector",[14]="glassworks",[11]="light-collector"}
    local required={[9]=true,[12]=true,[13]=true}
    local extra=false
    for i=1,15 do
      local fixed=spots[i]
      local placed=z.channels[i]
      local icon=fixed or (placed and "light-guide")
      local b=grid.add{type="sprite-button",sprite=icon and "item/vitrea-"..icon or nil,
        tooltip=ui.loc(fixed or (placed and "remove" or "add")),tags={vitrea_manifest="segment",value=i}}
      b.style.width=42
      b.style.height=42
      if fixed then b.ignored_by_interaction=true
      elseif placed and not required[i] then extra=true end
    end
    local north,west=z.channels[9],z.channels[12] and z.channels[13]
    if sources_joined(z.channels) then
      line("source-conflict",amber)
    else
      if north and west then line("connected",teal,spectral.signed(bands[550].bonus),spectral.signed(bands[600].bonus))
      elseif north or west then
        local nm=north and 550 or 600
        line("one-connected",teal,nm,spectral.signed(spectral.bands[nm].bonus))
      else line("gap",amber,S.percent) end
      if extra then line("stray",muted) end
    end
    line("guide-note",muted)
  elseif n==2 then
    choices("nm",wavelengths.nms)
    line("centres",muted)
    choices("distance",trials)
    line("elbows",muted)
    choices("bends",{0,1,2,4})
    ui.button(box,"fork","split",nil,z.split)
    local leg=budget.measure(z.nm,z.distance,z.bends,z.split)
    local solved=z.distance==distance and z.bends==0 and not z.split and leg.usable and z.nm==fastest(distance,0,false)
    line("readout",leg.usable and teal or amber,leg.range,leg.left,S.signal_percent(leg.power,3),spectral.signed(leg.bonus))
    if not leg.usable then line(leg.beyond and "far" or "dim",amber,S.percent)
    elseif solved then line("range-ok",teal,z.nm,distance)
    else line("range-change",amber,distance) end
  elseif n==3 then
    choices("output",wavelengths.nms)
    line("strength",muted)
    choices("input",strengths)
    local out=z.automatic and L.choose(z.charge,z.output) or z.output
    if out==0 then line("shutdown",amber)
    else
      local mw=pump.demand(600,out,z.input/100,pump.level(p.force))
      local b=spectral.bands[out]
      line("converted",teal,out,budget.measure(out,0,0,false).limit,spectral.signed(b.bonus),string.format("%.1f",mw))
      if z.input<S.percent then line("surcharge",amber,S.percent) end
      if out==fastest(conversion,0,false) and z.input==50 then line("converter-ok",teal,out,conversion) end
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
    local modes=ui.top(box)
    ui.button(modes,"guide-mode","guide",nil,z.junction)
    ui.button(modes,"beam-mode","beam",nil,not z.amp and not z.junction)
    ui.button(w<500 and box or modes,"amp-mode","amp",nil,z.amp)
    line("outputs",muted)
    choices("outputs",{1,2,3})
    if z.amp then
      line("strength",muted)
      choices("amp_input",strengths)
      local mw=pump.amplifier(z.amp_input/100,pump.level(p.force),z.outputs)
      line("amp-load",z.amp_input<S.percent and amber or teal,
        string.format("%.0f",pump.factor(z.outputs)*100),string.format("%.1f",mw))
      if z.amp_input<S.percent then line("surcharge",amber,S.percent) end
      line("amp-help",muted)
    else
      line(z.junction and "guide-grade" or "split-grade",muted)
      choices("splitter",{50,75,95,100})
      local share=z.junction and grades.guide_share(z.splitter,z.outputs) or grades.split_share(z.splitter,z.outputs)
      line("split-note",muted,string.format("%.0f",100*share),string.format("%.1f",80*share))
      line("centres",muted)
      choices("distance",routes)
      line("elbows",muted)
      choices("bends",{0,1,2,4})
      -- Only the junction tile changes material. A Beam splitter carries
      -- forward the cost per tile of the incoming standard guide.
      local cost=z.distance*grades.unit
      if z.junction then cost=cost-grades.unit+grades.by_purity[z.splitter].cost end
      local leg=budget.measure(700,z.distance,z.bends,share,cost)
      line("receiver-strength",leg.usable and teal or amber,S.signal_percent(leg.power,3))
      line(leg.beyond and "far" or leg.weak and "dim" or "branches",leg.usable and teal or amber,S.percent)
    end
  else
    line("first-grade",muted,mix_front)
    choices("front",{50,75,95,100})
    line("second-grade",muted,mix_back)
    choices("back",{50,75,95,100})
    local a,b=L.mixed(z.front,z.back)
    line("points",a.usable and teal or amber,a.cost,string.format("%.2f",a.cost/grades.unit),S.signal_percent(a.power,2),bands[550].range*grades.unit)
    if a.usable then
      line("spare",teal,a.left,b.left)
      if z.front==50 and z.back==100 then line("fibre-ok",teal) end
    else line(a.beyond and "far" or "dim",amber,S.percent) end
    line("purity-note",muted,grades.by_purity[50].cost,grades.by_purity[75].cost,grades.by_purity[95].cost,grades.by_purity[100].cost)
  end
  ui.button(box,"fact","fact")
end
return L
