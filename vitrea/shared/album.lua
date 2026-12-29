-- Shared by the prototype list and the player's optional on-demand command.
-- Track numbers also match the exported album. Keep them stable across releases.
local planet=require("scripts.world.planet")
local album={
  tracks={
    {id="first-refraction",title="First Refraction"},
    {id="annealing-cycle",title="Annealing Cycle"},
    {id="afterglow",title="Afterglow"},
    {id="birefringence",title="Birefringence"},
    {id="standing-waves",title="Standing Waves"},
    {id="critical-resonance",title="Critical Resonance"}
  },
  bonus={id="parhelion",title="Parhelion"},
  landing={id="first-foothold",title="First Foothold"}
}

local function choose(text)
  local slug=(text or ""):lower():match("^%s*(.-)%s*$"):gsub("%s+","-")
  for i,t in ipairs(album.tracks) do
    if slug==tostring(i) or slug==t.id then return t end
  end
  if slug==album.bonus.id then return album.bonus end
  if slug==album.landing.id then return album.landing end
end

function album.play(player,text)
  if not player then return end
  local t=choose(text)
  if not t then
    local items={}
    for i,entry in ipairs(album.tracks) do items[i]=i.."  "..entry.title end
    player.print({"vitrea-music.list",table.concat(items,"\n"),album.bonus.title,album.landing.title})
    return
  end
  if not planet.is_vitrea(player.surface) then
    player.print({"vitrea-music.away"})
    return
  end
  -- Use the local music bus. Let the engine handle volume and surface changes.
  player.play_music{name="vitrea-"..t.id,skip_natural_pause=true,delay_duration=0,
    fade_out_duration=60,pause_duration=0,fade_in_duration=30}
  player.print({"vitrea-music.selected",t.title})
  return t.id
end

function album.command(cmd)
  if cmd.player_index then album.play(game.get_player(cmd.player_index),cmd.parameter) end
end

return album
