-- Transient mineral glints and nest debris.
for i,scale in ipairs{.27,.39,.35} do
  local chip={type="optimized-particle",name="vitrea-nest-fragment-"..i,life_time=184,
    fade_away_duration=60,vertical_acceleration=.0045,render_layer="higher-object-above",
    movement_modifier_when_on_ground=.21,render_layer_when_on_ground="object",pictures={}}
  for j=1,4 do
    chip.pictures[j]={filename="__vitrea__/graphics/storm-nest-fragments.png",size=64,
      x=64*(j-1),y=64*(i-1),scale=scale*(.82+.068*j)}
    local rubble=table.deepcopy(chip.pictures[j])
    rubble.type="sprite"
    rubble.name="vitrea-nest-remnant-"..i.."-"..j
    data:extend{rubble}
  end
  data:extend{chip}
end
