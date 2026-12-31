local V={}
local R=require("scripts.optics.light-readout")
local limits=require("scripts.optics.light-budget")
local P=require("scripts.optics.light-projection")
local F=require("scripts.world.fissures")
local grades=require("shared.fibre-grades")
local S=require("shared.spectral")
local pump=require("scripts.optics.converter-power")
local mint,amber,warn={.51,1,.76},{1,.82,.39},{1,.49,.33}
local blue={.51,.85,1}
local grey={.81,.83,.86}
local A,X="vitrea-amplifying-splitter","vitrea-wavelength-converter"
local W,H,T="vitrea-glassworks","vitrea-light-boiler","vitrea-spectrum-reactor"
local PRESS="vitrea-diamond-press"
local window="vitrea_light_plan"
local function tr(id,...) return {"vitrea-planner."..id,...} end
local function ratio(value)
  return string.format("%.2f",100*value):gsub("%.?0+$","").."%"
end
local function split_share(r)
  return ratio(r.split_share or limits.split_share)
end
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
  local title=k==X and tr("conversion",stage and stage.output or 550)
    or (stage and "amplifier" or "amp-next")
  field(box,title,demand(mw),strength and strength<S.threshold and warn or blue)
  if stage then
    field(box,"input",tr("strength",stage.input,R.percent(strength)),strength<S.threshold and warn or R.hue(stage.input))
    if k==A and stage.output_count>0 then
      field(box,"outlet-count",stage.output_count.." / 3")
      field(box,"amp-factor",ratio(pump.factor(stage.output_count)),blue)
    end
    if strength<S.threshold and stage.output_count~=0 then
      note(box,tr("surcharge"),warn,width)
    end
  end
end
-- A connected but blocked guide still sets the load and loss. Only the
-- lit sides have a signal to display at the splitter itself.
local function outlets(box,r,value,color)
  local active=0
  for d=0,3 do
    if bit32.btest(r.output_mask,2^d) then active=active+1 end
  end
  if r.output_count~=active then field(box,"outlet-count",r.output_count.." / 3",amber) end
  field(box,"active-count",active.." / 3",active>0 and mint or grey)
  for d=0,3 do
    if bit32.btest(r.output_mask,2^d) then field(box,tr("outlet",tr("side-"..d)),value,color) end
  end
end
local function inlet(box,side,value,color)
  field(box,side and tr("inlet",tr("side-"..side)) or "input",value,color)
end
local function amplifier(box,r,width)
  local stage=r.amplifier
  local weak=stage.strength<S.threshold and stage.output_count>0
  note(box,{"entity-name."..A},mint,width)
  if r.reason then note(box,R.problem(r),warn,width) end
  field(box,"band",stage.input.." nm",R.hue(stage.input))
  inlet(box,stage.input_side,R.percent(stage.strength).."%",weak and warn or nil)
  outlets(box,stage,"100%",mint)
  if stage.output_count>0 then
    field(box,"amp-factor",ratio(pump.factor(stage.output_count)),blue)
  else note(box,tr("amp-idle"),grey,width) end
  field(box,{"vitrea-tuning.load"},demand(stage.mw),weak and warn or blue)
  if weak then note(box,tr("surcharge"),warn,width) end
  note(box,tr("amp-tip"),grey,width)
end
-- The solver records travel direction. A southbound beam reaches the
-- north port. Compare a planned change with the live value on that port.
local function receiver(box,r,projected,width)
  local counts=projected and tr("planned-count",r.live_count,r.input_count)
    or tr("live-count",r.live_count)
  field(box,"inputs",counts,r.speed and mint or amber)
  if r.kind==PRESS then
    note(box,tr("press-tip",S.percent),blue,width)
  elseif r.fault then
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
  if r.kind==PRESS then
    field(box,"speed",F.signed(r.speed or 0).."%",r.speed and r.speed<0 and amber or mint)
  elseif r.speed then field(box,"combined",F.signed(r.speed).."%",mint) end
  if r.input_count>1 then note(box,tr("fallback"),grey,width) end
end
local function reactor(box,r,width)
  note(box,{"entity-name."..T},mint,width)
  field(box,"inputs",r.receiver_plan and tr("planned-count",r.live_count,r.input_count)
    or tr("live-count",r.live_count),r.fault and amber or mint)
  for i=0,3 do
    local ray=r.sockets[(i+2)%4]
    if ray then
      field(box,"side-"..i,tr("strength",ray.nm,R.percent(ray.power)),
        (ray.reason or ray.power<S.threshold) and warn or R.hue(ray.nm))
    end
  end
  if r.fault then
    local why={(r.fault=="direct" and "vitrea-optics." or "vitrea-power.")..r.fault}
    if r.fault=="weak" then why[2]=S.percent end
    note(box,why,amber,width)
  else note(box,tr("pair-ok"),mint,width) end
end
local function panel(p,r,plan,held,pinned,details)
  local width=math.max(278,math.min(310,math.floor(p.display_resolution.width/p.display_scale*.28)))
  local compact=p.display_resolution.height/p.display_scale<800
  local workshop=r.kind==W or r.kind==PRESS
  if workshop then width=math.max(width,320) end
  local frame=p.gui.left.add{type="frame",name=window,direction="vertical"}
  frame.style.width=width
  local title=frame.add{type="flow",direction="horizontal"}
  title.style.horizontally_stretchable=true
  title.add{type="label",style="frame_title",caption=tr("title")}
  title.add{type="empty-widget"}.style.horizontally_stretchable=true
  local grade=r.reason=="open" and P.line_grade(held) or nil
  local budget=R.extension(r,grade)
  local is_plan=r.plan or r.receiver_plan
  local badge=title.add{type="label",caption=tr((plan or pinned) and "ruler" or is_plan and "planned"
    or budget~=r and "preview" or "live")}
  badge.style.font_color=(plan or pinned or is_plan or budget~=r) and blue or mint
  badge.style.font="default-bold"
  local inner=frame.add{type="frame",style="inside_shallow_frame",direction="vertical"}
  inner.style.horizontally_stretchable=true
  inner.style.padding=8
  local parent=inner
  if workshop or compact then
    parent=inner.add{type="scroll-pane",horizontal_scroll_policy="never",vertical_scroll_policy="auto"}
    parent.style.maximal_height=math.max(240,math.floor(p.display_resolution.height/p.display_scale)-180)
    parent.style.horizontally_stretchable=true
  end
  local box=parent.add{type="flow",direction="vertical"}
  box.style.horizontally_stretchable=true
  box.style.vertical_spacing=compact and 0 or 2
  local text_width=width-((workshop or compact) and 66 or 50)
  if r.disconnected then
    note(box,{"entity-name."..r.name},blue,text_width)
    note(box,tr("unlit"),amber,text_width)
    note(box,tr(r.kind=="vitrea-light-bridge" and "bridge-tip" or
      r.kind==A and "amp-tip" or r.kind==X and "rear-tip" or "feed-tip"),grey,text_width)
    return frame
  end
  if r.bridge then
    note(box,{"entity-name.vitrea-light-bridge"},mint,text_width)
    field(box,"band",r.nm.." nm",R.hue(r.nm))
    if r.gap then field(box,"spacing",tr("length-value",r.gap),r.reason and warn or mint) end
    field(box,"max-span",tr("length-value",limits.span[r.nm]),blue)
    if r.reason then note(box,R.problem(r),warn,text_width) end
    note(box,tr("centres"),grey,text_width)
    return frame
  end
  if plan then
    field(box,"guides",tr("guide-count",plan.count,plan.purity),blue)
    note(box,tr("clear"),grey,text_width)
  end
  if r.splitter then
    local grade=grades.by_purity[r.split_purity] or grades.list[1]
    local output=r.power*r.split_share
    local value,color=R.percent(output).."%",output<S.threshold and warn or mint
    local heading=r.guide_fork and tr(r.output_count==3 and "guide-cross" or "guide-t")
      or {"entity-name."..grade.splitter}
    note(box,heading,mint,text_width)
    field(box,r.guide_fork and "guide-purity" or "split-purity",grade.purity.."%",blue)
    field(box,"band",r.nm.." nm",R.hue(r.nm))
    inlet(box,r.input_side,R.percent(r.power).."%",r.power<S.threshold and warn or nil)
    field(box,"split-loss",ratio(1-r.split_share),amber)
    outlets(box,r,value,color)
    if r.output_count<3 then
      local share=r.guide_fork and grades.guide_share(grade.purity,3) or grades.split_share(grade,3)
      note(box,tr("split-third",math.floor(100*share+.5)),grey,text_width)
    end
    note(box,tr(r.guide_fork and "guide-tip" or "split-tip"),grey,text_width)
    return frame
  end
  if r.kind==A and r.amplifier and (r.at_input or r.reason=="unpowered") and not plan then
    amplifier(box,r,text_width)
    return frame
  end
  if pinned then note(box,tr("pinned"),blue,text_width) end
  if r.kind==T and r.sockets then
    reactor(box,r,text_width)
    if r.blank or not plan then return frame end
  end
  local signalColor=budget.usable and mint or warn
  local alert=plan and plan.block or r.reason and r.reason~="open"
  if plan and plan.block_reason=="range" then
    note(box,{"vitrea-optics.range"},warn,text_width)
  elseif alert and not (r.kind==W and r.reason=="weak" and r.fault) then
    note(box,r.reason and r.reason~="open" and R.problem(r) or tr("blocked"),warn,text_width)
  elseif r.at_input then
    note(box,tr("device-input",{"entity-name."..r.kind}),blue,text_width)
  elseif r.reason=="open" then
    note(box,tr("remaining",budget.left,budget.purity),budget.left>0 and mint or amber,text_width)
  elseif r.machine and r.machine.valid then
    note(box,{"entity-name."..r.kind},mint,text_width)
  end
  if workshop then
    receiver(box,r,is_plan or plan,text_width)
    if r.blank or not details then return frame end
    box.add{type="line"}
  end
  field(box,"band",r.nm.." nm",R.hue(r.nm))
  if grades.kind(held)=="vitrea-light-bridge" or r.reason=="bridge-range" then
    field(box,"max-span",tr("length-value",limits.span[r.nm]),blue)
  end
  field(box,tr("power",S.percent),R.percent(budget.power).."%",signalColor)
  local meter=box.add{type="progressbar",value=math.min(1,budget.power)}
  meter.style.horizontally_stretchable=true
  meter.style.height=7
  meter.style.color=signalColor
  field(box,"length",tr("length-value",r.dist))
  if r.kind~=T and r.kind~=PRESS and not r.used then field(box,"speed",F.signed(r.bonus).."%",R.hue(r.nm)) end
  if r.kind==H and r.speed then field(box,"combined",F.signed(r.speed).."%",mint) end
  if budget.weak and not workshop and r.kind~=T then note(box,tr("weak",S.percent),warn,text_width) end
  local hint=r.reason=="open" and not plan and not pinned
  if not details then
    if hint then note(box,tr("hint"),grey,text_width) end
    return frame
  end
  box.add{type="line"}
  if budget.cost~=r.dist*grades.unit then
    field(box,"effective",tr("length-value",string.format("%.2f",budget.cost/grades.unit)))
  end
  field(box,"budget",tr("points",budget.cost,r.budget),budget.beyond and warn or blue)
  if r.reason=="open" then
    field(box,"compare",tr("options",R.extension(r,grades.list[1]).left,R.extension(r,grades.list[4]).left),blue)
  end
  if r.bends>0 then field(box,"bends",tr("loss",r.bends,string.format("%.2f",100*(1-limits.bend_share^r.bends)))) end
  if r.span>0 then field(box,"spans",tr("loss",r.span,string.format("%.2f",100*(1-(1-r.loss)^(r.span_cost/grades.unit))))) end
  if r.split then field(box,"split-total",split_share(r),amber) end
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
  if hint then note(box,tr("hint"),grey,text_width) end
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
-- ALT and blueprint captions share a player-local layout. Reserve the
-- horizontal extent in world tiles so closely packed outputs cannot overlap.
local function caption(r,held)
  if r.reason=="open" then
    local b=R.extension(r,P.line_grade(held))
    if b.weak then return tr("low",R.percent(b.power)),warn end
    return tr("open",r.nm,b.left),b.left==0 and amber or nil
  elseif r.reason then
    return tr("fault-"..(r.reason=="range" and "range" or r.reason=="weak" and "weak" or "route")),warn
  else
    return tr("terminal",r.nm,r.dist,R.percent(r.power)),r.weak and warn or nil
  end
end
local function label(p,v,row,shown,next_tile)
  local x,y=row.mark.x,row.mark.y-.6
  if next_tile and row.direction==0 then y=y-1 end
  local align=R.alignment(row)
  -- On a one-tile branch, a centred label above the south guide would
  -- cover the splitter itself. Place the text outside its footprint.
  if row.short_exit then
    if row.direction==2 then y=row.mark.y+(next_tile and 2.2 or 1.2)
    elseif row.direction==1 then x,align=x+.5,"left"
    elseif row.direction==3 then x,align=x-.5,"right" end
  end
  local w=row.plan and 5.2 or 3.8
  local left=align=="center" and x-w/2 or align=="right" and x-w or x
  for _,at in ipairs(shown) do
    if math.abs(at.y-y)<.85 and at.right>left and at.left<left+w then return end
  end
  shown[#shown+1]={left=left,right=left+w,y=y}
  local text,color=caption(row,v.held)
  if row.plan then text=tr("estimate",text) end
  v.art[#v.art+1]=rendering.draw_text{surface=p.surface,players={p},
    target={x,y},text=text,vertical_alignment="bottom",alignment=align,
    color=color or row.plan and blue or R.hue(row.nm),scale=.8}
end
local function distance(a,b)
  return (a.x-b.x)^2+(a.y-b.y)^2
end
local function focus_on(rows,selected,point,held,covered)
  local focus,score
  if selected then
    local kind=P.kind(selected)
    local far_view
    for _,r in ipairs(rows) do
      -- When both sides have a source, prefer the obstruction seen from
      -- this tower. Only an unlit far tower borrows the other end's view.
      if r.stop_far and r.stop_far==selected.unit_number then far_view=r.far_view end
      local match,part=R.contains(r,selected.unit_number)
      if match then
        if part then return part end
        if r.machine==selected and r.used then return r end
        local d=distance(r.mark,point)
        if not score or d<score then score,focus=d,r end
      end
    end
    if focus then return focus end
    if far_view then return far_view end
    if kind==W or kind==PRESS or kind==T then return R.blank(selected) end
    local unlit={disconnected=true,kind=kind,name=grades.name(selected),plan=selected.name=="entity-ghost"}
    -- A planned conflict can cut a real route before it gets this far.
    -- Only a changed source whose live path included the selection counts.
    for id in pairs(covered or {}) do
      local source=storage.vitrea_optics.sources[id]
      if source and source.plans then
        for _,live in ipairs(source.plans) do
          if R.contains(live,selected.unit_number) then unlit.plan=true return unlit end
        end
      end
    end
    return unlit
  end
  -- With no explicit selection only offer an open end close to the build.
  -- Picking up another optical building must never inspect a distant factory.
  if not P.line_grade(held) then return end
  for _,r in ipairs(rows) do
    if r.reason=="open" and not r.vacant then
      local d=distance(r.mark,point)
      if d<=12*12 and (not score or d<score) then score,focus=d,r end
    end
  end
  return focus
end
function V.draw(p,v,rows,plan,selected,pinned,covered)
  V.clear(p,v)
  v.art={}
  local point=selected and selected.position or v.at or p.position
  local focus=plan and plan.row or pinned or focus_on(rows,selected,point,v.held,covered)
  if plan then
    for _,l in ipairs(plan.lines) do
      v.art[#v.art+1]=rendering.draw_line{surface=p.surface,players={p},from=l[1],to=l[2],
        draw_on_ground=true,width=4,color=blue,dash_length=.42,gap_length=.2}
    end
    marker(p,v,plan.start.p,mint)
    marker(p,v,plan.block or plan.goal,plan.block and warn or blue)
  elseif focus and focus.mark then
    marker(p,v,focus.mark,(focus.weak or focus.fault or focus.reason and focus.reason~="open") and warn or mint)
  end
  local next_marker
  if focus then
    panel(p,focus,plan,v.held,pinned,plan or (v.alt and selected))
    if v.held and not plan and focus.reason=="open" and focus.flexible then
      local nextcell=P.move(focus.p,focus.direction,1)
      local grade=P.line_grade(v.held) or grades.by_purity[focus.purity]
      if p.surface.can_place_entity{name=grade.guide,force=p.force,position=nextcell}
        and not P.blocked(p.surface,nextcell) then
        marker(p,v,nextcell,R.extension(focus,grade).left>0 and blue or warn)
        next_marker=true
      end
    end
  end
  if not v.alt and not v.held then return end
  local list,shown={},{}
  if focus and focus.at_input and not plan then label(p,v,focus,shown) end
  for _,row in ipairs(rows) do
    if not row.vacant and (not plan or plan.row.id~=row.id)
       and (row==focus or distance(row.mark,p.position)<128*128) then
      list[#list+1]={row=row,d=row==focus and -1 or distance(row.mark,point)}
    end
  end
  table.sort(list,function(a,b) return a.d<b.d end)
  for _,entry in ipairs(list) do
    label(p,v,entry.row,shown,next_marker and entry.row==focus)
    if #shown==32 then break end
  end
end
return V
