local H={}
local grades=require("shared.fibre-grades")
function H.terminal(name,body,output,index)
  local grade=grades.by_name[name]
  return grade.prefix:sub(8)..body..(output and "-out-" or "-")..index
end
return H
