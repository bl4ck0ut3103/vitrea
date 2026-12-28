-- Six full-length pieces in rotation, plus the first landing and a short bonus.
local album=require("shared.album")
local function clip(name,level)
  return {filename="__vitrea__/sound/horizon/"..name..".ogg",volume=level}
end
local function register(t,kind,source,weight)
  -- Explicit script tracks have no surface fields. album.play enforces Vitrea.
  local planets
  if kind~="script-track" then planets={"vitrea"} end
  data:extend{{type="ambient-sound",name="vitrea-"..t.id,title="Vitrea · "..t.title,
    planets=planets,track_type=kind,sound=source,weight=weight}}
end
register(album.landing,"hero-track",clip("descent",.60))
register(album.bonus,"script-track",clip("parhelion",.72))
for _,t in ipairs(album.tracks) do
  register(t,"main-track",{filename="__vitrea__/sound/music/"..t.id..".ogg",volume=.57},10)
end
local planet=data.raw.planet.vitrea
planet.persistent_ambient_sounds={
  base_ambience=clip("dunes",.47),wind=clip("updraft",.50),
  crossfade={order={"wind","base_ambience"},curve_type="cosine",
    from={control=.36,volume_percentage=0},to={control=1.8,volume_percentage=100}},
  semi_persistent={
    {sound=clip("resonance",.56),delay_mean_seconds=58,delay_variance_seconds=24}
  }
}
local grit={}
for i=1,8 do
  local s=clip("quartz-"..i,({.24,.39,.27,.34,.28,.36,.33,.31})[i])
  s.min_speed,s.max_speed=.93,1.08
  grit[#grit+1]=s
end
for _,tile in ipairs{"quartz-dust","dune","dune-crest","glass-crest","light-halo","lagoon-shore"} do
  local ground=data.raw.tile["vt-"..tile]
  ground.walking_sound={variations=grit}
  ground.landing_steps_sound={variations=grit}
end
