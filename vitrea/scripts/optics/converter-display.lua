-- The optical solver decides which guides carry light. Keep the visual
-- state in step with that result, including one-sided and blocked splits.
local F=require("scripts.world.fissures")
local S=require("shared.spectral")
local P=require("scripts.optics.converter-power")
local M={}
function M.clear(m)
  if m.pulse and m.pulse.valid then m.pulse.destroy() end
  if m.hot and m.hot.valid then m.hot.destroy() end
  if m.channels then
    for _,o in pairs(m.channels) do if o.valid then o.destroy() end end
  end
  m.pulse,m.hot,m.channels,m.shown_mask=nil,nil,nil,nil
end

-- Each arm covers precisely the last tile and a half from the rim to the
-- crystal. The incoming beam reaches the housing even during a brownout.
local function amplifier(m,inlet,mask)
  if not inlet then return end
  local e,hue=m.entity,F.bands[m.input].hue
  local at={entity=e,offset={0,2/64}}
  local function channel(side)
    return rendering.draw_sprite{sprite="vitrea-amplifier-channel-"..side,
      surface=e.surface,target=at,render_layer="object",tint=hue}
  end
  m.hot=channel(inlet)
  if mask==0 then return end
  m.channels={}
  for side=0,3 do
    if bit32.btest(mask,2^side) then m.channels[side]=channel(side) end
  end
  m.pulse=rendering.draw_animation{animation="vitrea-amplifier-pulse",surface=e.surface,
    target={entity=e,offset={0,3/64}},render_layer="object",tint=hue}
end

function M.update(m)
  local e=m.entity
  local live=m.powered and m.input or nil
  local inlet=m.amplifier and m.input and m.input_side or nil
  local mask=inlet and live and m.output_mask or 0
  -- The number of active outlets can stay the same when a branch changes sides.
  if m.shown_socket==m.socket and m.shown_outlets==m.outlets and m.shown_strength==m.strength
      and m.shown==live and m.shown_nm==m.nm and m.shown_dir==e.direction
      and m.shown_power==m.powered and m.shown_load==m.mw
      and m.shown_inlet==inlet and m.shown_mask==mask then return end
  M.clear(m)
  m.shown_inlet,m.shown_mask=inlet,mask
  m.shown_socket=m.socket
  m.shown_outlets,m.shown_strength,m.shown_load=m.outlets,m.strength,m.mw
  m.shown,m.shown_nm,m.shown_dir,m.shown_power=live,m.nm,e.direction,m.powered
  local diode=defines.entity_status_diode
  if m.amplifier then
    amplifier(m,inlet,mask)
  elseif live then
    local hue=F.bands[m.nm].hue
    local dir=math.floor((e.direction+2)/4)%4
    m.hot=rendering.draw_sprite{sprite="vitrea-converter-active-"..dir,surface=e.surface,
      target={entity=e,offset={0,1/64}},render_layer="object",tint=hue}
    m.pulse=rendering.draw_animation{animation="vitrea-converter-pulse",surface=e.surface,
      target={entity=e,offset={0,1/64}},render_layer="object",tint=hue}
  end
  if m.amplifier and e.to_be_deconstructed() then
    e.custom_status={diode=diode.yellow,label={"vitrea-power.paused"}}
  elseif m.disabled then
    e.custom_status={diode=diode.yellow,label={"vitrea-switch.converter-off"}}
  elseif live and m.socket then
    e.custom_status={diode=diode.yellow,label={"vitrea-converter.socket"}}
  elseif m.strength and m.strength<S.threshold and (not m.amplifier or (m.output_count or 0)>0) then
    e.custom_status={diode=m.powered and diode.yellow or diode.red,
      label={"vitrea-tuning.weak-status",P.weak_percent(m.strength),math.ceil(m.mw)}}
  elseif m.amplifier then
    local status=not m.powered and "power" or live and m.outlets or "ready"
    local active=mask~=0
    e.custom_status={diode=not m.powered and diode.red or active and diode.green or diode.yellow,
      label={"vitrea-amplifier."..status,m.input or 0,math.ceil(m.mw or P.standby_mw),S.signal_percent(m.strength or 0,1)}}
  elseif live then
    e.custom_status={diode=diode.green,label={"vitrea-converter.active",live,m.nm,math.ceil(m.mw or P.standby_mw)}}
  else
    e.custom_status={diode=m.powered and diode.yellow or diode.red,
      label={m.powered and "vitrea-converter.ready" or "vitrea-converter.power",m.nm,math.ceil(m.mw or P.standby_mw)}}
  end
end
return M
