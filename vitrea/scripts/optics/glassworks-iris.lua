-- The press, fan and sound cues keep the native recipe clock. The cover
-- has a separate, reversible stroke of 24 poses at two ticks per pose.
local I={}
local OPEN=24
local status=defines.entity_status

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

function I.remove(s,id)
  if s.irises then s.irises[id]=nil end
  close(s.shops[id])
end

-- A configuration change rebuilds the network. Hold the saved pose
-- until the first poll knows whether both optical inputs still work.
function I.restore(old,s)
  for id,r in pairs(old.shops) do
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
function I.sample(s,r)
  if r.iris and not r.iris.valid then close(r) end
  local goal=working(r) and OPEN or 0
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
