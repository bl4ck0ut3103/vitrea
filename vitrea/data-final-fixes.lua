-- Physical damage is also used for melee, shotgun pellets and cannon shells.
-- A second, mask-limited bullet hit lets the engine apply the firing weapon's
-- modifiers without also admitting those other attacks or buffing Nauvis DPS.
local function each(v)
  return ipairs(v and v.type and {v} or v or {})
end
local function mark_magazine(t)
  for _,trigger in each(t.action) do
    if trigger.type=="direct" then
      for _,delivery in each(trigger.action_delivery) do
        if delivery.type=="instant" then
          local original=delivery.target_effects
          local effects={}
          for _,effect in each(original) do
            effects[#effects+1]=effect
            if effect.type=="damage" and effect.damage.type=="physical" then
              effects[#effects+1]={
                type="nested-result",show_in_tooltip=false,
                -- Direct triggers ignore target masks unless filtering is enabled.
                action={type="direct",filter_enabled=true,trigger_target_mask={"vitrea-brood"},
                  action_delivery={type="instant",target_effects={
                    type="damage",damage={type="vitrea-bullet",amount=effect.damage.amount*2}
                  }}}
              }
            end
          end
          if original then delivery.target_effects=effects end
        end
      end
    end
  end
end
for _,ammo in pairs(data.raw.ammo) do
  if ammo.ammo_category=="bullet" and ammo.ammo_type then
    ammo.ammo_type=table.deepcopy(ammo.ammo_type)
    if ammo.ammo_type.action then mark_magazine(ammo.ammo_type)
    else for _,t in ipairs(ammo.ammo_type) do mark_magazine(t) end end
  end
end
local resists={}
for name in pairs(data.raw["damage-type"]) do
  if name~="vitrea-bullet" and name~="vitrea-prism" then
    resists[#resists+1]={type=name,percent=100}
  end
end
-- The hidden vitrea-burrowing-carrier inherits the same brood mask. Apply
-- the armour after all variants have been registered, including that form.
for _,class in ipairs{"unit","simple-entity-with-force","turret"} do
  for _,entity in pairs(data.raw[class]) do
    for _,mask in ipairs(entity.trigger_target_mask or {}) do
      if mask=="vitrea-brood" then
        entity.resistances=table.deepcopy(resists)
        break
      end
    end
  end
end

require("prototypes.orbit")
