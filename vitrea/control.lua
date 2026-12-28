-- Each event gets one native subscription. Keep handler order identical on every peer.
local modules={
  require("scripts.compat-recipes"),require("scripts.world.terrain_trim"),require("scripts.world.resource_map"),
  require("scripts.world.landing"),require("scripts.world.fissures"),require("scripts.mirroring"),
  require("scripts.optics.optical-switch"),require("scripts.optics.converter"),require("scripts.optics.optics"),require("scripts.optics.light-planner"),require("scripts.optics.tuning"),
  require("scripts.paint"),require("scripts.mining.deposits"),require("scripts.mining.excavator"),
  require("scripts.power.power"),require("scripts.power.power-panel"),require("scripts.world.resonance"),require("scripts.world.seismic"),
  require("scripts.world.storm-visuals"),require("scripts.brood.colonies"),require("scripts.world.landscape"),require("scripts.brood.ballistics"),require("scripts.brood.combat")}

local function init()
  for _,m in ipairs(modules) do if m.init then m.init() end end
end
script.on_init(init)
script.on_configuration_changed(init)

-- Build the dispatch lists once at load time. In particular, the per-tick
-- loop only visits modules that asked to receive game updates.
local listeners={}
local function add(id,handler)
  local list=listeners[id]
  if not list then list={} listeners[id]=list end
  list[#list+1]=handler
end
for _,m in ipairs(modules) do
  for id,handler in pairs(m.events or {}) do add(id,handler) end
  if m.tick then add(defines.events.on_tick,m.tick) end
end
for id,callbacks in pairs(listeners) do
  script.on_event(id,function(event)
    for _,handler in ipairs(callbacks) do handler(event) end
  end)
end
commands.add_command("vitrea-music",{"vitrea-music.help"},require("shared.album").command)
