-- Reuse the game's Enemies tab without enabling Nauvis's actual spawners.
data.raw.planet.vitrea.map_gen_settings.autoplace_controls["enemy-base"]={}

-- These are continuous material layers. Request all cardinal, corner,
-- U- and O-shaped mask layouts even when the mantle crosses a chunk.
for _,name in ipairs{"vt-brood-reef","vt-brood-nest","vt-brood-heart"} do
  local t=table.deepcopy(data.raw.tile["nuclear-ground"].variants.transition)
  t.spritesheet="__vitrea-graphics-2__/graphics/strata/brood-mantle-mask.png"
  data.raw.tile[name].variants.transition=t
end

-- Invert the outpost rotation in planet.lua. A colony close to a cell edge
-- needs to avoid the NEXT cell's heart too, even if it is still unexplored.
-- Work in u/v throughout, so all eight starter orientations are equivalent.
local function field(name,value)
  data:extend{{type="noise-expression",name="vt_colony_"..name,expression=value}}
end
field("p","54*(1-2*(vt_d4>0))")
field("q","39*(1-2*(vt_d5>0))")
field("heart_u","vt_u-vt_dx+vt_colony_p*(1-vt_rot)+vt_colony_q*vt_rot")
field("heart_v","vt_v-vt_dy+vt_colony_q*(1-vt_rot)+vt_colony_p*vt_rot")
field("habitat","clamp(0.61-1.6*vt_reef+0.15*vt_barren-0.18*vt_ridge,0,1)")

-- The 24-frame burrow strip includes the whole body. Keep exactly one
-- visible carrier while retaining the same collision, target mask, hit
-- points, death effects and bullet vulnerability through the last frame.
local burrowing=table.deepcopy(data.raw.unit["vitrea-brood-carrier"])
burrowing.name="vitrea-burrowing-carrier"
burrowing.localised_name={"entity-name.vitrea-brood-carrier"}
burrowing.hidden=true
burrowing.working_sound=nil
burrowing.run_animation={filename="__core__/graphics/empty.png",size=1,direction_count=1}
burrowing.attack_parameters.animation=table.deepcopy(burrowing.run_animation)
data:extend{burrowing}
require("prototypes.cliffs")
