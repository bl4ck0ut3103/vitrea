-- The optical solver decides which guides carry light. Keep the visual
-- state in step with that result, including one-sided and blocked splits.
local F=require("scripts.world.fissures")
local P=require("scripts.optics.converter-power")
local M={}
function M.clear(m)
  if m.pulse and m.pulse.valid then m.pulse.destroy() end
  if m.hot and m.hot.valid then m.hot.destroy() end
  m.pulse,m.hot=nil,nil
end
function M.update(m)
  local e=m.entity
  local live=m.powered and m.input or nil
  if m.amplifier and not m.outlets then live=nil end
  if m.shown_socket==m.socket and m.shown_outlets==m.outlets and m.shown_strength==m.strength and m.shown==live and m.shown_nm==m.nm and m.shown_dir==e.direction
      and m.shown_power==m.powered and m.shown_load==m.mw then return end
  m.shown_socket=m.socket
  m.shown_outlets,m.shown_strength,m.shown_load=m.outlets,m.strength,m.mw
  m.shown,m.shown_nm,m.shown_dir,m.shown_power=live,m.nm,e.direction,m.powered
  M.clear(m)
  local diode=defines.entity_status_diode
  if live then
    local hue=F.bands[m.nm].hue
    local dir=math.floor((e.direction+2)/4)%4
    local prefix=m.amplifier and "vitrea-amplifier-" or "vitrea-converter-"
    local path=m.outlets or "active"
    m.hot=rendering.draw_sprite{sprite=prefix..path.."-"..dir,surface=e.surface,
      target={entity=e,offset={0,1/64}},render_layer="object",tint=hue}
    if path~="input" then
      m.pulse=rendering.draw_animation{animation=prefix.."pulse",surface=e.surface,
        target={entity=e,offset={0,1/64}},render_layer="object",tint=hue}
    end
  end
  if m.disabled then
    e.custom_status={diode=diode.yellow,label={"vitrea-switch.converter-off"}}
  elseif live and m.socket then
    e.custom_status={diode=diode.yellow,label={"vitrea-converter.socket"}}
  elseif m.strength and m.strength<.30 then
    e.custom_status={diode=m.powered and diode.yellow or diode.red,
      label={"vitrea-tuning.weak-status",P.weak_percent(m.strength),math.ceil(m.mw)}}
  elseif m.amplifier then
    local status=not m.powered and "power" or live and m.outlets or "ready"
    if status=="left" or status=="right" then status="single" end
    local active=live and m.outlets~="input"
    e.custom_status={diode=not m.powered and diode.red or active and diode.green or diode.yellow,
      label={"vitrea-amplifier."..status,m.input or 0,math.ceil(m.mw or 100),string.format("%.1f",(m.strength or 0)*100)}}
  elseif live then
    e.custom_status={diode=diode.green,label={"vitrea-converter.active",live,m.nm,math.ceil(m.mw or 100)}}
  else
    e.custom_status={diode=m.powered and diode.yellow or diode.red,
      label={m.powered and "vitrea-converter.ready" or "vitrea-converter.power",m.nm,math.ceil(m.mw or 100)}}
  end
end
return M
