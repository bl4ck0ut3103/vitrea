local badged_icons=require("prototypes.integration").badged_icons
local mining=require("shared.config.mining")
local amounts={stock=mining.batch,rated=mining.output_limit,buffer=mining.buffer_slots}
local meter="vitrea-mill-meter"
local icon="__vitrea__/icons/crystal-excavator.png"
local port={wire={red={0,0},green={0,0}},shadow={red={0,0},green={0,0}}}
local empty={filename="__core__/graphics/empty.png",size=1}
data:extend{
  {type="item-subgroup",name="vitrea-mill-readings",group="signals",order="zy[vitrea-mill]"},
  {type="constant-combinator",name=meter,icon=icon,icon_size=64,
    flags={"not-on-map","not-deconstructable","not-blueprintable","not-flammable",
      "not-upgradable","not-in-kill-statistics","hide-alt-info"},
    hidden=true,hidden_in_factoriopedia=true,selectable_in_game=false,
    allow_copy_paste=false,draw_circuit_wires=false,draw_copper_wires=false,
    collision_mask={layers={}},collision_box={{-.01,-.01},{.01,.01}},
    sprites={north=empty,east=empty,south=empty,west=empty},
    activity_led_light_offsets={{0,0},{0,0},{0,0},{0,0}},
    circuit_wire_connection_points={port,port,port,port},circuit_wire_max_distance=1}
}
for i,entry in ipairs(require("__vitrea__.shared.mill-signals")) do
  local key,letter=entry[1],entry[2]
  local signal=data.raw["virtual-signal"]["signal-"..letter]
  data:extend{{type="virtual-signal",name="vitrea-mill-"..key,
    localised_description=amounts[key] and {"virtual-signal-description.vitrea-mill-"..key,tostring(amounts[key])},
    icons=badged_icons(signal,{.64,.89,1},{icon=icon,icon_size=64,scale=.223,shift={-9,9}}),
    subgroup="vitrea-mill-readings",order=string.format("%02d",i)}}
end
