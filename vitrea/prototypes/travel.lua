-- Vitrea's two paths share one orbit. Use Space Age's native spawn curve
-- builder so the navigation preview and actual asteroid lanes stay in sync.
local a=require("__space-age__.prototypes.planet.asteroid-spawn-definitions")
local function lane(stations)
  local route={type_ratios={}}
  for _,size in ipairs{"chunk","small","medium"} do route["probability_on_range_"..size]={} end
  for i,s in ipairs(stations) do
    route.type_ratios[i]={position=s[1],ratios=s[2]}
    for column,size in ipairs{"chunk","small","medium"} do
      route["probability_on_range_"..size][i]={
        position=s[1],probability=s[2+column],angle_when_stopped=a[size.."_angle"]}
    end
  end
  return route
end

-- Position, metallic/carbonic/oxide/promethium weights, chunk, small, medium.
-- Space Age normalises each column by its largest weight. Keep the sum of
-- the three resulting medium rates below the usual inner-system peak.
local orbit={.90,{4,3,3,0},.0034,0,.00165}
local arc=lane{
  {.10,a.gleba_ratio,a.gleba_chunks,0,a.gleba_medium},
  {.26,{5,3,2,0},.0095,.00025,.0015},
  {.43,{3,3,7,0},.0061,.0011,.0055},
  {.58,{3,4,8,0},.0058,.0014,.0049},
  {.74,{4,5,4,0},.0041,.0004,.0026},
  orbit
}
local belt=lane{
  {.10,a.vulcanus_ratio,a.vulcanus_chunks,0,a.vulcanus_medium},
  {.28,{8,3,2,0},.0037,.00045,.0066},
  {.41,{5,4,2,0},.0045,.0003,.0026},
  {.50,{3,6,3,0},.0072,.0002,.00115},
  {.61,{5,4,3,0},.0044,.0005,.0029},
  {.73,{8,3,3,0},.0032,.00085,.0062},
  orbit
}
return {
  orbit=a.spawn_definitions(arc,orbit[1]),
  icy=a.spawn_definitions(arc),
  metallic=a.spawn_definitions(belt),
}
