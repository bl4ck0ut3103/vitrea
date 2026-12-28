-- Space Age assembles the shared dust effects during data-updates.
-- The client handles rotation, lighting and transitions for every platform.
local function globe(name)
  return {filename="__vitrea__/graphics/orbit/"..name..".png",width=2048,height=1024}
end
local settings=table.deepcopy(data.raw.planet.nauvis.platform_surface_render_parameters)
settings.platform_backdrop={
  position={-610,530},radius=607,parallax_strength={.95,.95},
  planet_axis={-21,11},planet_axis_deviation_amplitude={7,5},
  planet_axis_deviation_seconds={691,829},rotation_seconds=-360,
  light_direction={-.42,.23,.67},light_radius=8.1,light_intensity_contrast=.32,
  atmosphere_color={.078,.06,.122,.11},atmosphere_thickness=.024,
  atmosphere_ray_light_color_1={.39,.18,.114,1},atmosphere_ray_light_color_2={.072,.09,.16,1},
  specular_intensity=.74,emission_scalar=1.5,emission_scales_with_shadow=true,
  surface_vertical_offset=.08,surface_normal_intensity=.18,
  planet_surface=globe("quartz"),planet_normal=globe("crust"),
  planet_reflectivity=globe("glass"),planet_emission=globe("rift"),
  cloudiness=.43,cloud_vertical_offset=.024,cloud_panning_rate=-.14,
  cloud_flow_intensity=.51,cloud_normal_intensity=.72,
  global_cloud=globe("cirrus"),global_cloud_normal=globe("vapour"),
  global_cloud_flow=globe("flow")
}
data.raw.planet.vitrea.platform_surface_render_parameters=settings
