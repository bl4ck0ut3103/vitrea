-- The press, fan and sound cues keep the native recipe clock. The cover
-- has a separate, reversible stroke of 48 ticks.
local I={}
local OPEN=48
local status=defines.entity_status
local bands=require("scripts.world.fissures").bands

local function working(r)
  if r.reason then return false end
  local e=r.entity
  local mode=e.status
  -- is_crafting() alone stays true through a complete power cut.
  return mode==status.working or (mode==status.low_power and e.is_crafting() and e.energy>0)
end

local function close(r)
  if r.iris and r.iris.valid then r.iris.destroy() end
  r.iris,r.stroke=nil,nil
end

local function extinguish(r)
  if r.work_beam and r.work_beam.valid then r.work_beam.destroy() end
  r.work_beam,r.beam_dir,r.beam_head,r.beam_nm=nil,nil,nil,nil
end

-- Only the winning optical path illuminates the workpiece. Its direction
-- is in world coordinates, just like the four symmetric receiver sockets.
-- Changing the wavelength at a fixed port preserves the moving light pulse.
local function illuminate(r,hit,head)
  local beam=r.work_beam
  if not hit then
    if beam then extinguish(r) end
    return
  end
  if beam and beam.valid and r.beam_dir==hit.dir and r.beam_head==head then
    if r.beam_nm~=hit.nm then
      beam.color=bands[hit.nm].hue
      r.beam_nm=hit.nm
    end
    return
  end
  if beam then extinguish(r) end
  local e=r.entity
  r.work_beam=rendering.draw_animation{
    animation="vitrea-glassworks-beam-"..head.."-"..hit.dir,
    surface=e.surface,target={entity=e,offset={0,3/64}},render_layer="object",
    tint=bands[hit.nm].hue,animation_speed=1}
  r.beam_dir,r.beam_head,r.beam_nm=hit.dir,head,hit.nm
end

function I.remove(s,id)
  if s.irises then s.irises[id]=nil end
  extinguish(s.shops[id])
  close(s.shops[id])
end

-- A stationary cover can survive an update without a configuration change.
-- Every old pose lies at an even tick in the new stroke.
function I.upgrade(s)
  for _,r in pairs(s.shops) do
    if r.iris and r.iris.valid and r.stroke then
      r.stroke=r.stroke*2
      r.iris.animation_frame=r.stroke-1
    end
  end
  s.iris_frames=OPEN
end

-- A configuration change rebuilds the network. Hold the saved pose
-- until the first poll checks the recipe's optical inputs.
function I.restore(old,s)
  s.iris_frames=old.iris_frames
  for id,r in pairs(old.shops) do
    extinguish(r)
    if r.iris and r.iris.valid then
      local fresh=s.shops[id]
      if fresh and fresh.entity==r.entity then
        fresh.iris,fresh.stroke=r.iris,r.stroke
      else
        close(r)
      end
    end
  end
end

-- Reuse the optical receiver poll. Stationary lids need no frame updates.
function I.sample(s,r,vessel)
  if r.iris and not r.iris.valid then close(r) end
  local active=working(r)
  illuminate(r,active and r.active_hit,vessel and 2 or 1)
  local goal=active and OPEN or 0
  if (r.stroke or 0)==goal then return end
  s.irises=s.irises or {}
  s.irises[r.entity.unit_number]=r
end

function I.advance(s)
  local moving=s.irises
  for id,r in pairs(moving) do
    local e=r.entity
    if not e.valid then
      moving[id]=nil
    else
      local goal=working(r) and OPEN or 0
      local n=r.stroke or 0
      if n<goal then n=n+1 elseif n>goal then n=n-1 end
      if n==0 then
        close(r)
      else
        if not (r.iris and r.iris.valid) then
          r.iris=rendering.draw_animation{animation="vitrea-glassworks-iris",
            surface=e.surface,target={entity=e,offset={0,2/64}},render_layer="object",
            animation_speed=0}
        end
        r.iris.animation_frame=n-1
        r.stroke=n
      end
      if n==goal then moving[id]=nil end
    end
  end
  if not next(moving) then s.irises=nil end
end

return I
