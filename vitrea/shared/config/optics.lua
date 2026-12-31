-- Input settings use whole percentages. Routing, tooltips and power
-- calculations share the same fractions, independent of entity quality.
local O=require("shared.config.options")
local bend=O.int("bend-loss",5,0,25,"b-01")
local C={
  bend_loss=bend/100,bend_share=(100-bend)/100,
  attenuation_multiplier=O.double("attenuation-multiplier",1,.1,2,"b-02"),
  bridge_multiplier=O.double("bridge-span-multiplier",1,.5,2,"b-03"),
  threshold=O.int("minimum-signal",20,10,30,"b-04")/100,
  min_span=2,max_span=12,unit=30,grades={}
}

-- Each outlet retains this fraction of the incoming signal. The loss of
-- a tee and a cross can be tuned independently for each fibre grade.
local function grade(index,purity,cost,split,triple,tee,cross)
  local loss2=O.int("guide-tee-loss-"..purity,tee,0,90,"b-1"..index.."-1")
  local loss3=O.int("guide-cross-loss-"..purity,cross,0,90,"b-1"..index.."-2")
  C.grades[purity]={cost=cost,split_share=split,triple_share=triple,
    tee_share=(100-loss2)/100,cross_share=(100-loss3)/100}
end
grade(1,50, 30,.80,.75,50,60)
grade(2,75, 24,.85,.81,47,57)
grade(3,95, 20,.88,.85,44,54)
grade(4,100,15,.90,.89,40,50)
return C
