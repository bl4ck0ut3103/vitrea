local V={}
local R=require("scripts.optics.light-readout")
local limits=require("scripts.optics.light-budget")
local share=limits.split_share
local split_share=string.format("%.0f%%",100*share)
local P=require("scripts.optics.light-projection")
local F=require("scripts.world.fissures")
local grades=require("shared.fibre-grades")
local S=require("shared.spectral")
local mint,amber,warn={.51,1,.76},{1,.82,.39},{1,.49,.33}
local blue={.51,.85,1}
local grey={.81,.83,.86}
local A,X="vitrea-amplifying-splitter","vitrea-wavelength-converter"
local W="vitrea-glassworks"
local window="vitrea_light_plan"
local function tr(id,...) return {"vitrea-planner."..id,...} end
local function field(box,id,value,color)
  local row=box.add{type="flow",direction="horizontal"}
  row.style.horizontally_stretchable=true
  row.add{type="label",caption=type(id)=="table" and id or tr(id)}.style.font_color=grey
  row.add{type="empty-widget"}.style.horizontally_stretchable=true
  local cell=row.add{type="label",caption=value}
  cell.style.font="default-bold"
  cell.style.font_color=color or {1,1,1}
end
local function note(box,text,color,width)
  local line=box.add{type="label",caption=text}
  line.style.single_line=false
  line.style.width=width
  line.style.font_color=color
  line.style.font=color==grey and "default-small" or "default-bold"
end
local function demand(mw)
  if not mw then return tr("out") end
  if mw>=1000 then return string.format("%.2f GW",mw/1000) end
  return string.format("%.1f MW",mw)
end
local function station(box,r,k,stage,width,grade)
  local mw,strength
  if stage then mw,strength=stage.mw,stage.strength
  else mw,strength=R.next_device(r,k,nil,grade) end
  local title=k==X and tr("conversion",stage and stage.output or 550) or "amplifier"
  field(box,title,demand(mw),strength and strength<.3 and warn or blue)
  if stage then
    field(box,"input",tr("strength",stage.input,R.percent(strength)),strength<.3 and warn or R.hue(stage.input))
    if strength<.3 then
      note(box,tr("surcharge"),warn,width)
    end
  end
end
-- The solver records travel direction. A southbound beam reaches the
-- north port. Compare a planned change with the live value on that port.
local function receiver(box,r,projected,width)
  local counts=projected and tr("planned-count",r.live_count,r.input_count)
    or tr("live-count",r.live_count)
  field(box,"inputs",counts,r.speed and mint or amber)
  if r.fault then
    note(box,S.status(r.fault),amber,width)
  else
    note(box,S.requirement(),blue,width)
  end
  local live,active={}
  if projected and r.machine.valid then
    local hits,weak
    hits,weak,active=R.live(r.machine)
    for _,hit in ipairs(hits) do live[hit.dir]=hit end
    for _,ray in ipairs(weak or {}) do live[ray.direction]=ray end
  end
  local function strength(ray)
    return ray and tr("strength",ray.nm,R.percent(ray.power)) or "–"
  end
  local function side(i) return tr("side-"..(i%4)) end
  for i=0,3 do
    local dir=(i+2)%4
    local ray,current=r.sockets[dir],live[dir]
    -- If only the selected source changes, label the existing reading once.
    -- A second reading is useful only when the signal itself will change.
    local changed=projected and (not current or not ray or ray.nm~=current.nm
      or ray.power~=current.power)
    if current and changed then
      field(box,tr(current==active and "live-used-side" or "live-side",side(i)),strength(current),grey)
    end
    if ray or current then
      local used=ray and ray.used
      local weak=not ray or ray.power<S.threshold
      local title=side(i)
      if changed then title=tr(used and "planned-used-side" or "planned-side",title)
      elseif projected and used and current~=active then title=tr("planned-used-side",title)
      elseif projected and not used and current==active then title=tr("live-used-side",title)
      elseif used then title=tr("used-side",title)
      elseif not weak then title=tr("backup-side",title) end
      field(box,title,strength(ray),
        weak and warn or used and mint or R.hue(ray.nm))
    end
  end
  if r.speed then field(box,"combined",F.signed(r.speed).."%",mint) end
  if r.input_count>1 then note(box,tr("fallback"),grey,width) end
end
local function panel(p,r,plan,held)
  local width=math.max(278,math.min(310,math.floor(p.display_resolution.width/p.display_scale*.28)))
  local compact=p.display_resolution.height/p.display_scale<800
  if r.kind==W then width=math.max(width,320) end
  local frame=p.gui.left.add{type="frame",name=window,direction="vertical"}
  frame.style.width=width
  local title=frame.add{type="flow",direction="horizontal"}
  title.style.horizontally_stretchable=true
  title.add{type="label",style="frame_title",caption=tr("title")}
  title.add{type="empty-widget"}.style.horizontally_stretchable=true
  local is_plan=r.plan or r.receiver_plan
  local badge=title.add{type="label",caption=tr(plan and "ruler" or is_plan and "planned" or "live")}
  badge.style.font_color=(plan or is_plan) and blue or mint
  badge.style.font="default-bold"
  local inner=frame.add{type="frame",style="inside_shallow_frame",direction="vertical"}
  inner.style.horizontally_stretchable=true
  inner.style.padding=8
  local parent=inner
  if r.kind==W then
    parent=inner.add{type="scroll-pane",horizontal_scroll_policy="never",vertical_scroll_policy="auto"}
    parent.style.maximal_height=math.max(240,math.floor(p.display_resolution.height/p.display_scale)-180)
    parent.style.horizontally_stretchable=true
  end
  local box=parent.add{type="flow",direction="vertical"}
  box.style.horizontally_stretchable=true
  box.style.vertical_spacing=compact and 0 or 2
  local text_width=width-(r.kind==W and 66 or 50)
  if r.bridge then
    note(box,{"entity-name.vitrea-light-bridge"},mint,text_width)
    field(box,"band",r.nm.." nm",R.hue(r.nm))
    if r.gap then field(box,"spacing",tr("length-value",r.gap),r.reason and warn or mint) end
    field(box,"max-span",tr("length-value",limits.span[r.nm]),blue)
    if r.reason then note(box,R.problem(r),warn,text_width) end
    note(box,tr("centres"),grey,text_width)
    return frame
  end
  if r.splitter then
    local output=r.power*share
    local value,color=R.percent(output).."%",output<.30 and warn or mint
    note(box,{"entity-name.vitrea-beam-splitter"},mint,text_width)
    field(box,"band",r.nm.." nm",R.hue(r.nm))
    field(box,"input",R.percent(r.power).."%")
    field(box,"split",split_share,amber)
    field(box,"straight",value,color)
    field(box,"reflected",value,color)
    note(box,tr("split-tip"),grey,text_width)
    return frame
  end
  local grade=r.reason=="open" and grades.by_name[held] or nil
  local budget=R.extension(r,grade)
  local signalColor=budget.usable and mint or warn
  local alert=plan and plan.block or r.reason and r.reason~="open"
  if alert and not (r.kind==W and r.reason=="weak" and r.fault) then
    note(box,r.reason and r.reason~="open" and R.problem(r) or tr("blocked"),warn,text_width)
  elseif r.reason=="open" then
    note(box,tr("remaining",budget.left,budget.purity),budget.left>0 and mint or warn,text_width)
  elseif r.machine and r.machine.valid then
    note(box,{"entity-name."..r.kind},mint,text_width)
  end
  if r.kind==W then
    receiver(box,r,is_plan or plan,text_width)
    if r.blank then return frame end
    box.add{type="line"}
  end
  field(box,"band",r.nm.." nm",R.hue(r.nm))
  if grades.kind(held)=="vitrea-light-bridge" or r.reason=="bridge-range" then
    field(box,"max-span",tr("length-value",limits.span[r.nm]),blue)
  end
  field(box,"length",tr("length-value",r.dist))
  field(box,"effective",tr("length-value",string.format("%.2f",budget.cost/grades.unit)))
  field(box,"budget",tr("points",budget.cost,r.budget),r.beyond and warn or blue)
  if r.reason=="open" then
    field(box,"compare",tr("options",R.extension(r,grades.list[1]).left,R.extension(r,grades.list[4]).left),blue)
  end
  field(box,"power",R.percent(budget.power).."%",signalColor)
  local meter=box.add{type="progressbar",value=math.min(1,budget.power)}
  meter.style.horizontally_stretchable=true
  meter.style.height=7
  meter.style.color=signalColor
  field(box,"speed",F.signed(r.bonus).."%",R.hue(r.nm))
  if r.kind~=W and r.speed then field(box,"combined",F.signed(r.speed).."%",mint) end
  if r.bends>0 then field(box,"bends",tr("loss",r.bends,string.format("%.2f",100*(1-.95^r.bends)))) end
  if r.span>0 then field(box,"spans",tr("loss",r.span,string.format("%.2f",100*(1-(1-r.loss)^(r.span_cost/grades.unit))))) end
  if r.split then field(box,"split",split_share,amber) end
  if r.weak and r.kind~=W then note(box,tr("weak"),warn,text_width) end
  if plan then field(box,"guides",tr("guide-count",plan.count,plan.purity),blue) end
  if r.converter or r.amplifier then
    box.add{type="line"}
    note(box,tr("load"),blue,text_width)
    if r.converter then station(box,r,X,r.converter,text_width) end
    if r.amplifier then station(box,r,A,r.amplifier,text_width) end
  elseif r.reason=="open" and not alert then
    box.add{type="line"}
    note(box,tr("next"),blue,text_width)
    station(box,r,X,nil,nil,grade)
    station(box,r,A,nil,nil,grade)
  end
  note(box,tr(plan and "clear" or "hint"),grey,text_width)
  return frame
end
function V.clear(p,v)
  if p and p.valid then
    local frame=p.gui.left[window]
    if frame then frame.destroy() end
  end
  if v and v.art then
    for _,obj in ipairs(v.art) do if obj.valid then obj.destroy() end end
    v.art=nil
  end
end
local function marker(p,v,pos,color)
  v.art[#v.art+1]=rendering.draw_rectangle{surface=p.surface,players={p},width=3,
    left_top={pos.x-.47,pos.y-.47},right_bottom={pos.x+.47,pos.y+.47},color=color,filled=false}
end
local function label(p,v,row)
  local text=R.label(row)
  if row.plan then text=tr("estimate",text) end
  local bad=row.reason and row.reason~="open" or row.weak
  v.art[#v.art+1]=rendering.draw_text{surface=p.surface,players={p},
    target={row.mark.x,row.mark.y-.6},text=text,vertical_alignment="bottom",alignment=R.alignment(row),
    color=bad and warn or row.plan and blue or R.hue(row.nm),scale=.8}
end
local function close(a,b)
  return math.abs(a.x-b.x)<8 and math.abs(a.y-b.y)<2.1
end
local function distance(a,b)
  return (a.x-b.x)^2+(a.y-b.y)^2
end
function V.draw(p,v,rows,plan,selected)
  V.clear(p,v)
  v.art={}
  local point=selected and selected.position or v.at or p.position
  local list={}
  local focus,score
  for _,row in ipairs(rows) do
    local d=distance(row.mark,point)
    local match,fork
    if selected then match,fork=R.contains(row,selected.unit_number) end
    if match or (v.held and d<=112*112) then
      local rank=d+(match and -1e8 or row.reason=="open" and -1e5 or 0)
      if row.machine==selected and row.kind==W and row.used then rank=rank-1000 end
      if not score or rank<score then score,focus=rank,fork or row end
    end
    if (v.held or row.plan) and (not plan or plan.row.id~=row.id) and distance(row.mark,p.position)<128*128 then
      list[#list+1]={row=row,d=d}
    end
  end
  if plan then
    focus=plan.row
    for _,l in ipairs(plan.lines) do
      -- A northbound ruler crosses its own ALT caption at the source.
      v.art[#v.art+1]=rendering.draw_line{surface=p.surface,players={p},from=l[1],to=l[2],
        draw_on_ground=true,width=4,color=blue,dash_length=.42,gap_length=.2}
    end
    marker(p,v,plan.block or plan.goal,plan.block and warn or blue)
  elseif selected and P.kind(selected)==W and (not focus or focus.machine~=selected) then
    focus=R.blank(selected)
  elseif focus then
    marker(p,v,focus.mark,(focus.reason and focus.reason~="open") and warn or mint)
  end
  if focus then
    panel(p,focus,plan,v.held)
    if v.held and not plan and focus.reason=="open" and focus.flexible then
      local nextcell=P.move(focus.p,focus.direction,1)
      local grade=grades.by_name[v.held] or grades.by_purity[focus.purity]
      if p.surface.can_place_entity{name=grade.guide,force=p.force,position=nextcell} then
        marker(p,v,nextcell,R.extension(focus,grade).left>0 and blue or warn)
      end
    end
  end
  -- Keep the nearest labels legible in dense arrays of open ends.
  table.sort(list,function(a,b) return a.d<b.d end)
  local shown={}
  for _,entry in ipairs(list) do
    local r=entry.row
    if r.plan or not v.alt then
      local overlap=false
      for _,at in ipairs(shown) do if close(at,r.mark) then overlap=true break end end
      if not overlap then
        label(p,v,r)
        shown[#shown+1]=r.mark
        if #shown==10 then break end
      end
    end
  end
end
return V
