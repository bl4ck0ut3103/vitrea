-- Each event gets one native subscription. Keep handler order identical on every peer.
local modules={
  require("scripts.compat-recipes"),require("scripts.world.terrain_trim"),require("scripts.world.resource_map"),
  require("scripts.world.landing"),require("scripts.world.fissures"),require("scripts.mirroring"),
  require("scripts.optics.optical-switch"),require("scripts.optics.converter"),require("scripts.optics.optics"),
  require("scripts.optics.spectral-upgrade"),require("scripts.optics.splitter-research"),
  require("scripts.optics.light-planner"),require("scripts.optics.tuning"),
  require("scripts.paint"),require("scripts.mining.deposits"),require("scripts.mining.excavator"),
  require("scripts.world.chart-markers"),
  require("scripts.power.power"),require("scripts.power.power-panel"),require("scripts.world.resonance"),require("scripts.world.seismic"),
  require("scripts.world.storm-visuals"),require("scripts.brood.colonies"),require("scripts.world.landscape"),require("scripts.brood.ballistics"),
  require("scripts.brood.swarmhost"),require("scripts.brood.combat")}

local function init(event)
  local change=event and event.mod_changes and event.mod_changes.vitrea
  for _,m in ipairs(modules) do if m.init then m.init(change and change.old_version) end end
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
  local cloning=id==defines.events.on_entity_cloned
  script.on_event(id,function(event)
    for _,handler in ipairs(callbacks) do
      -- A helper's owner may discard its native clone during this dispatch.
      if cloning and not event.destination.valid then return end
      handler(event)
    end
  end)
end
commands.add_command("vitrea-music",{"vitrea-music.help"},require("shared.album").command)
