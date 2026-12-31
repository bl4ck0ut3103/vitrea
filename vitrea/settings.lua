-- All factory-wide options are startup settings. Prototype generation
-- and the live simulation must read the same values on every peer.
local options=require("shared.config.options")
options.catalog={}
require("shared.config.optics")
require("shared.config.wavelengths")
require("shared.config.enemies")
require("shared.config.worldgen")
data:extend(options.catalog)
