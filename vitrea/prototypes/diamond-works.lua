-- Two dedicated pressure-line machines. The native fluid boxes rotate with
-- the body, while guide-index.lua indexes the boiler's perpendicular axis.
local assets = "__vitrea__/graphics/"
local function pipe(kind, fluid, direction, boiler)
  return require("prototypes.pipe-collars")({
    production_type = kind, filter = fluid, volume = 3000,
    pipe_connections = {{flow_direction = kind, direction = direction,
      position = {0, direction == defines.direction.south and 2 or -2}}}
  },false,boiler)
end

local function sound(key, volume)
  return {filename = "__vitrea__/sound/" .. key .. ".ogg", volume = volume, audible_distance_modifier = 0.6}
end

-- Four pitches of the nine-blade rotor fit in 229 frames. Offsets pick
-- the closest equivalent phase for each quarter turn of the housing.
local rotor_phase = {0, 186, 143, 43}
local function cycle(boiler, direction)
  local sequence = {}
  if boiler then
    for frame = 0, 228 do sequence[frame + 1] = (frame + rotor_phase[direction + 1]) % 229 + 1 end
  else
    -- One four-second stroke. Keep the original one-second dwell
    -- under pressure without storing another 60 identical images.
    for tick = 0, 239 do
      local pose = tick <= 100 and tick or tick <= 160 and 100 or tick - 60
      sequence[tick + 1] = pose + 1
    end
  end
  return sequence
end

local function building(key, category, hp, power, boiler)
  local name = "vitrea-" .. key
  -- At crafting speed one the machine advances half an animation
  -- frame per tick. Keep the impeller at 0.7 degrees per tick.
  local rate = boiler and (2 * .7 * 229 / 160) or 2
  local animation, work, heat = {}, {}, {}
  -- The rear crosshead stands in front of the north inserter even while
  -- stopped. Keep the low casing, steam connection and shadows below it.
  local head = {always_draw=true, render_layer="above-inserters", secondary_draw_order=-1}
  local body_sheet = boiler and "roadmap/ports-boiler/body" or "industry/" .. key
  local shadow_sheet = boiler and "roadmap/ports-boiler/shadow" or key .. "-shadow"
  for i, face in ipairs({"north","east","south","west"}) do
    local d = i - 1
    local sequence = cycle(boiler, d)
    local suffix = boiler and ".png" or "-" .. d .. ".png"
    -- All shifts are measured from the machine centre in the Blender
    -- orthographic studio at 64px/tile. Only the moving window is tiled.
    local body = {
      filename = assets .. body_sheet .. ".png", x = d*448, size = 448,
      scale = .5, shift = {0, -.9375}, repeat_count = #sequence, animation_speed = rate
    }
    local shade = {
      filename = assets .. shadow_sheet .. ".png", x = d*704, width = 704, height = 384,
      scale = .5, shift = {2.5, 0}, draw_as_shadow = true, repeat_count = #sequence, animation_speed = rate
    }
    animation[face] = {layers = {body, shade}}
    if not boiler then
      -- Reuse the upper 224 x 160 window of the stationary render. Its
      -- centre is 172 source pixels above the anchor at 64 pixels/tile.
      head[face .. "_animation"] = {
        filename=body.filename, x=body.x+112, y=32, width=224, height=160,
        scale=.5, shift={0,-172/64}
      }
    end
    work[face .. "_animation"] = {
      filename = assets .. "industry/" .. key .. "-run" .. suffix,
      width = boiler and 112 or 176, height = boiler and 96 or 272, scale = .5,
      shift = {0, (boiler and -106 or -109)/64},
      line_length = boiler and 23 or 15, frame_count = boiler and 229 or 180,
      frame_sequence = sequence, animation_speed = rate
    }
    -- Keep only the heat source luminous at dusk. The blade and ram
    -- holdouts follow the same frame sequence as the moving metal.
    heat[face .. "_animation"] = {
      filename = assets .. "industry/" .. key .. "-heat" .. suffix,
      width = boiler and 112 or 96, height = boiler and 96 or 64, scale = .5,
      shift = {0, (boiler and -104 or -58)/64}, draw_as_glow = true,
      line_length = boiler and 23 or 15, frame_count = boiler and 229 or 180,
      frame_sequence = sequence, animation_speed = rate
    }
  end
  local fluid = {pipe("input", boiler and "water" or "steam", defines.direction.south, boiler)}
  if boiler then fluid[2] = pipe("output", "steam", defines.direction.north, boiler) end
  local working = {
    sound = sound(boiler and "BoilerFlow" or "PressPump", boiler and .24 or .26),
    max_sounds_per_prototype = 3, fade_in_ticks = 14, fade_out_ticks = 24,
  }
  if not boiler then
    working.sound_accents = {
      {frame = 100, sound = sound("PressSeat", .45)}, {frame = 160, sound = sound("PressVent", .24)}
    }
  end
  local lamps = {light = {
    intensity = boiler and .58 or .41, size = boiler and 7 or 6,
    color = {r = 1, g = .58, b = .21}
  }}
  local visuals = {work, heat, lamps}
  if not boiler then
    work.render_layer = head.render_layer
    heat.render_layer, heat.secondary_draw_order = head.render_layer, 1
    table.insert(visuals, 1, head)
  end
  data:extend{{
    type = "assembling-machine", name = name, icon = "__vitrea__/icons/" .. key .. ".png", icon_size = 64,
    flags = {"placeable-player","player-creation"}, minable = {mining_time = .5, result = name},
    max_health = hp, resistances = {{type = "fire", percent = 75}}, impact_category = "metal",
    collision_box = {{-2.32,-2.32},{2.32,2.32}}, selection_box = {{-2.5,-2.5},{2.5,2.5}},
    collision_mask = {layers = {item=true,object=true,player=true,water_tile=true,["vitrea-guide-layer"]=true}},
    dying_explosion = "big-explosion",
    surface_conditions = boiler and {{property = "vitrea", min = 1, max = 1}} or nil,
    crafting_speed = 1, crafting_categories = {category},
    fixed_recipe = boiler and "vitrea-photothermal-steam" or nil,
    energy_source = {type = "electric", usage_priority = "secondary-input",
      emissions_per_minute = {pollution = boiler and 1 or 5}},
    module_slots = boiler and 2 or 4, energy_usage = power,
    effect_receiver = {speed_limits = {low = -.9, high = 1000}},
    allowed_effects = boiler and {"speed","consumption","pollution"} or
        {"speed","consumption","productivity","pollution","quality"},
    circuit_wire_max_distance = 9,
    circuit_connector = table.deepcopy(data.raw["assembling-machine"]["assembling-machine-3"].circuit_connector),
    graphics_set = {animation = animation, working_visualisations = visuals},
    match_animation_speed_to_activity = true, animation_random_start_frame = false,
    icon_draw_specification = {shift = {0, -.35}, scale = 1.2},
    fluid_boxes = fluid, fluid_boxes_off_when_no_fluid_recipe = false, working_sound = working
  }}
end

building("light-boiler", "vitrea-photothermal", 750, "1MW", true)
building("diamond-press", "vitrea-compression", 1150, "3MW", false)
