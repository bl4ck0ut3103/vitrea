-- Read-only instruments. The native drill, governor and outlet remain the
-- only sources of work, tool wear, item production and inventory changes.
local M={}
local governor=require("scripts.mining.excavator-governor")
local fields=require("shared.mill-signals")
local meter="vitrea-mill-meter"
local red,green=defines.wire_connector_id.circuit_red,defines.wire_connector_id.circuit_green
local grades={normal=1,uncommon=2,rare=3,epic=4,legendary=5}
local function rank(q) return q and (grades[q.name] or q.level+1) or 0 end
local function round(n) return math.floor(n+.5) end
local function seconds(t) return math.max(0,math.ceil(t-1e-8)) end

-- A quality bit lasts 20% longer per quality level. wear() in excavator.lua
-- refunds only the first 99% of its gauge and samples every three ticks.
-- Recover the pending refund as well, even in the middle of a sample.
local function tools(e,r)
  local b=e.burner
  local installed=b.currently_burning
  local remain,health,grade=0,0
  if installed then
    local raw=b.remaining_burning_fuel
    local full=installed.name.fuel_value
    local prev=r.last and r.last>=raw and r.last or full
    grade=installed.quality
    remain=raw+math.max(0,prev-full*.01)*grade.level/4.95
    health=100*remain/(full*(1+grade.level*.2))
  end
  local reserve,spares=0
  for _,stack in ipairs(e.get_fuel_inventory().get_contents()) do
    local q=prototypes.quality[stack.quality]
    spares=spares or q
    reserve=reserve+stack.count
    remain=remain+stack.count*prototypes.item[stack.name].fuel_value*(1+q.level*.2)
  end
  return remain,health,grade,reserve,spares
end
function M.read(r)
  local e=r.machine
  local capacity,prod=governor.rating(r)
  local stock=r.ore and r.ore.valid and r.ore.amount or 0
  local active=stock>0 and not e.disabled_by_script and e.status==defines.entity_status.working
  local reserve_j,health,grade,spares,next_grade=tools(e,r)
  local power=e.prototype.get_max_energy_usage(e.quality)*60*(1+e.consumption_bonus)
  local drain=e.prototype.resource_drain_rate_percent*.01*e.quality.mining_drill_resource_drain_multiplier
  local depletion=0
  if capacity>0 and drain>0 then
    -- One primary finish rolls the drill's drain chance. Productivity
    -- adds separate 20-item finishes and consumes no extra ore. Subtract
    -- the primary fraction already cut, including governor-held progress.
    local work=math.max(0,stock/drain-(r.governor.primary or 0))
    depletion=seconds(work*20*(1+prod)/capacity)
  end
  local avg=r.history
  return {
    stock=stock,rate=active and capacity or 0,rated=capacity,
    mean=avg and avg.total/math.max(1,avg.count) or 0,
    buffer=r.inventory.get_item_count(),stack=1+e.force.belt_stack_size_bonus,active=active and 1 or 0,
    condition=health>0 and math.max(1,math.min(100,round(health))) or 0,
    quality=rank(grade),bit_grade=grade,
    reserve=spares,spares=rank(next_grade),reserve_grade=next_grade,
    autonomy=power>0 and seconds(reserve_j/power) or 0,
    depletion=depletion,productivity=100*prod,drain=100*drain,power=power/1000
  }
end

-- Keep a fixed-size history of actual primary and bonus finishes.
-- An idle or blocked mill ages out previous throughput without consuming
-- tools or advancing either forecast. No per-tick inventory scans.
function M.start(r,old)
  r.history=old and old.history or {buckets={},total=0,count=0,index=1,last=game.tick}
end
local function sample(r,tick)
  local h,m=r.history,r.governor
  if not h or not m or tick-h.last<60 then return end
  local count=m.produced or 0
  h.total=h.total-(h.buckets[h.index] or 0)+count
  h.buckets[h.index]=count
  h.index=h.index%60+1
  h.count=math.min(60,h.count+1)
  h.last=tick
  m.produced=0
end
function M.remove(r)
  if r.meter and r.meter.valid then r.meter.destroy() end
  r.meter,r.sent=nil,nil
end
local function external(e,id,h)
  local p=e.get_wire_connector(id,false)
  if not p or p.real_connection_count==0 then return end
  if h and p.real_connection_count==1 and p.real_connections[1].target.owner==h then return end
  return p
end
local function link(e,id,connector)
  local port=e.get_wire_connector(id,true)
  if port.real_connection_count==0 and connector then
    port.connect_to(connector,false,defines.wire_origin.script)
  elseif not connector and port.connection_count>0 then
    port.disconnect_all(defines.wire_origin.script)
  end
end
-- Connect an invisible sender at the existing red/green sockets only
-- while a real external wire exists. Native input conditions, resource
-- readout, player wiring and blueprints remain owned by the real drill.
function M.tick(r,tick,id)
  sample(r,tick)
  if (tick+id)%15~=0 then return end
  local e,h=r.machine,r.meter
  if h and not h.valid then M.remove(r) h=nil end
  local a,b=external(e,red,h),external(e,green,h)
  if not (a or b) then
    if h then M.remove(r) end
    return
  end
  if not h then
    h=e.surface.create_entity{name=meter,position=e.position,force=e.force,create_build_effect_smoke=false}
    if not h then return end
    h.destructible=false
    h.operable=false
    h.rotatable=false
    r.meter=h
  end
  if h.force~=e.force then h.force=e.force end
  link(h,red,a)
  link(h,green,b)
  local reading=M.read(r)
  local next_values,changed={},false
  for i,key in ipairs(fields) do
    local value=math.max(-2147483648,math.min(2147483647,round(reading[key[1]])))
    next_values[i]=value
    if not r.sent or r.sent[i]~=value then changed=true end
  end
  if not changed then return end
  local cb=h.get_or_create_control_behavior()
  local s=cb.get_section(1) or cb.add_section()
  local filters={}
  for i,entry in ipairs(fields) do
    filters[i]={value={type="virtual",name="vitrea-mill-"..entry[1],quality="normal"},min=next_values[i]}
  end
  s.filters=filters
  r.sent=next_values
end
return M
