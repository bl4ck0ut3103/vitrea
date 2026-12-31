-- Refresh periods for visible windows, in ticks. Machine sampling and
-- circuit processing keep their own rates, independent of open windows.
local ui={planner=6, panel=10, hopper=12, manifest=60}
for key,ticks in pairs(ui) do
  assert(ticks%1==0 and ticks>0,"Invalid Vitrea refresh period: "..key)
end
return ui
