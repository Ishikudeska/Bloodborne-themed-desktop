-- Yharnam \ Echoes
-- Blood Echoes = kilobytes received over the network (Rainmeter's cumulative counter).
-- Insight      = hours since Windows started.

local function commas(n)
  local s = tostring(math.floor(n))
  local out = s:reverse():gsub('(%d%d%d)', '%1,'):reverse()
  return (out:gsub('^,', ''))
end

local net, uptime

function Initialize()
  net = SKIN:GetMeasure('MeasureNet')
  uptime = SKIN:GetMeasure('MeasureUptime')
end

function Update()
  local kb = (net and net:GetValue() or 0) / 1024
  local hours = (uptime and uptime:GetValue() or 0) / 3600
  SKIN:Bang('!SetVariable', 'Echoes', commas(kb))
  SKIN:Bang('!SetVariable', 'Insight', tostring(math.floor(hours)))
  return kb
end
