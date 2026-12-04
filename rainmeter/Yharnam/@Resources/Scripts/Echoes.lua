-- Yharnam \ Echoes
-- Blood Echoes = time at your desk, counted by YharnamHelper.ps1 into echoes.txt
--               (three lines: echoes, active seconds, state).
-- Insight      = hours since Windows started.

local dataFile, uptime

local function duration(seconds)
  local h = math.floor(seconds / 3600)
  local m = math.floor((seconds % 3600) / 60)
  if h > 0 then return string.format('%dh %02dm', h, m) end
  return string.format('%dm', m)
end

function Initialize()
  dataFile = SELF:GetOption('DataFile', '')
  uptime = SKIN:GetMeasure('MeasureUptime')
end

function Update()
  local echoes, active, state = '0', 0, 'idle'
  local file = io.open(dataFile, 'r')
  if file then
    echoes = file:read('*l') or '0'
    active = tonumber(file:read('*l') or '0') or 0
    state = file:read('*l') or 'idle'
    file:close()
  end
  if not echoes:match('^%d+$') then echoes = '0' end

  SKIN:Bang('!SetVariable', 'Echoes', echoes)
  SKIN:Bang('!SetVariable', 'ActiveText', duration(active))
  -- Dim the count while it is paused.
  SKIN:Bang('!SetVariable', 'EchoAlpha', state == 'active' and '255' or '150')
  SKIN:Bang('!SetVariable', 'Insight', tostring(math.floor((uptime and uptime:GetValue() or 0) / 3600)))
  return tonumber(echoes) or 0
end
