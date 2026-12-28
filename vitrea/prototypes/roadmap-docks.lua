-- Low-profile lateral optical ports and their guide connections.
for _,i in ipairs{1,3} do
  local id="glass-riser-out-"..i
  data:extend{{type="sprite",name="vitrea-"..id,filename="__vitrea__/graphics/"..id..".png",
    width=96,height=96,scale=.5}}
end
