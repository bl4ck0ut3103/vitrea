-- Unmodified Crystal Excavator, in items per second. Each cut is one
-- native mining finish, including when it comes from productivity.
local M={
  batch=20, mining_speed=.4, output_limit=240,
  prismatic_rate=4, bulk_rate=15, -- sulfur and carbon
  module_slots=8, buffer_slots=48,
  power_mw=1, drive_ticks=3, bit_energy_mj=60,
  min_effect=-.8, max_speed_bonus=5, max_productivity_bonus=2
}

function M.mining_time(rate)
  return M.batch*M.mining_speed/rate
end

-- Integer tick spacing enforces the cap in every rolling second.
M.finish_gap=60*M.batch/M.output_limit
assert(M.finish_gap>=1 and M.finish_gap%1==0 and 60%M.finish_gap==0,
  "Excavator output limit must fit whole batches at even intervals in 60 ticks")
M.drive_reserve=M.power_mw*1e6*M.drive_ticks/60
return M
