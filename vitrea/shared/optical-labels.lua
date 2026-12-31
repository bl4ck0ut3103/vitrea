-- Data-stage LocalisedStrings only accept string or nested string arguments.
-- Let the route calculator resolve both the signal floor and the hard cap.
local budget=require("scripts.optics.light-budget")
local spectrum=require("shared.config.wavelengths")
local optics=require("shared.config.optics")
local pump=require("shared.optical-power")
local optical=require("shared.config.power").optical
local minimum=tostring(require("shared.spectral").percent)
local standard=optics.grades[50]
local L={}

-- A straight run of standard fibre at full strength is the common reference
-- for all four readouts. Resolve the signal floor once per band, not per entity.
local straight={}
for _,band in ipairs(spectrum.list) do
  straight[band.nm]=budget.measure(band.nm,0,0,false,0,standard.cost)
end
function L.ranges(nm)
  local leg=straight[nm]
  return leg.limit,leg.range
end

function L.amplifier_guide()
  return {"vitrea-amplifier.guide",minimum,
    tostring(pump.amplifier(1,0,1)/1000),tostring(pump.amplifier(1,0,2)/1000),tostring(pump.amplifier(1,0,3)/1000),
    tostring(pump.standby_mw),tostring(optical.surcharge_min_mw/1000),tostring(optical.surcharge_max_mw/1000),
    tostring(pump.factor(2)),tostring(pump.factor(3))}
end

local function percent(value) return string.format("%.0f",100*value) end
local function speed(nm)
  local bonus=spectrum.bands[nm].bonus
  local signed=(bonus>0 and "+" or "")..tostring(bonus)
  local whole,fraction=signed:match("^([%+%-]?%d+)%.(%d+)$")
  return whole and {"vitrea-field.decimal",whole,fraction} or signed
end
local function reach(nm,grade)
  local leg=not grade and straight[nm] or budget.measure(nm,0,0,false,0,grade.cost)
  return tostring(leg.limit)
end

function L.hardware(grade,field)
  local key="entity-description."..grade[field]
  if field=="guide" then
    return {key,percent(grade.tee_share),percent(grade.cross_share),reach(550,grade),tostring(grade.cost)}
  elseif field=="splitter" then
    return {key,percent(grade.split_share),percent(grade.triple_share)}
  end
  return {key,tostring(budget.span[400]),tostring(budget.span[700]),tostring(grade.cost)}
end

function L.research(grade)
  return {"technology-description."..grade.splitter_research,minimum,
    percent(grade.split_share),percent(grade.triple_share)}
end

function L.field(key)
  local id="vitrea-field."..key
  if key=="growth" or key=="bridge" then
    local rows={""}
    for _,band in ipairs(spectrum.list) do
      local nm=band.nm
      rows[#rows+1]=key=="growth" and {"vitrea-field.band",tostring(nm),speed(nm),reach(nm)}
        or {"vitrea-field.span",tostring(nm),tostring(band.bridge)}
    end
    return {id,key=="growth" and minimum or tostring(budget.min_span),rows}
  elseif key=="guide" then
    return {id,reach(400),reach(700),percent(optics.bend_loss),percent(standard.tee_share),percent(standard.cross_share)}
  elseif key=="splitter" then
    return {id,percent(standard.split_share),percent(standard.triple_share),percent(standard.split_share^2)}
  end
  return {id,minimum}
end

function L.manifest(key)
  local id="vitrea-manifest."..key
  if key=="range-help" then return {id,reach(400),speed(400),reach(700),speed(700)} end
  if key=="bridge-help" then return {id,tostring(standard.cost)} end
  return {id,minimum}
end
return L
