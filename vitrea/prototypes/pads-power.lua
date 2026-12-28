-- Cast frames for the solar concentrator and the three power stations.
-- These use a true tile-plane projection independent of the machinery above.
-- Only the stator remains fixed when the machine turns. The factory still
-- draws and sorts the original moving parts, sockets and shadows as before.
local path="__vitrea__/graphics/power/frames/"
local function seat(key,n,layers)
  local w=(n+1)*64
  table.insert(layers,1,{filename=path..key..".png",width=w,height=w,scale=.5})
  layers[#layers+1]={filename=path..key.."-shadow.png",width=w+64,height=w,
    scale=.5,shift={.5,0},draw_as_shadow=true}
end
local function station(kind,name,field,key,n)
  local images=data.raw[kind][name][field]
  for _,face in ipairs{"north","east","south","west"} do
    seat(key,n,images[face].layers)
  end
end
station("electric-energy-interface","vitrea-solar-kiln","pictures","kiln",7)
station("burner-generator","vitrea-fissure-dynamo","animation","dynamo",5)
station("container","vitrea-spectrum-reactor","picture","spectrum",7)
local panel=data.raw["solar-panel"]["vitrea-concentrator-solar-panel"]
local layers={panel.picture}
seat("panel",3,layers)
panel.picture={layers=layers}
