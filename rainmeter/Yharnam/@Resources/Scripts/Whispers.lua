-- Yharnam \ Whispers
-- Shows a random line from @Resources\Whispers.txt and changes it every #WhisperMinutes#.

local quotes = {}
local index = 0
local last = 0
local interval = 900

local function trim(s)
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

function Initialize()
  quotes = {}
  local path = SKIN:MakePathAbsolute(SELF:GetOption('QuotesFile', ''))
  local file = io.open(path, 'r')
  if file then
    for line in file:lines() do
      line = trim(line)
      if line ~= '' and line:sub(1, 1) ~= '#' then
        -- Brackets, hashes and double quotes would be read as Rainmeter syntax.
        line = line:gsub('[%[%]#"]', '')
        table.insert(quotes, line)
      end
    end
    file:close()
  end
  if #quotes == 0 then quotes = { 'Fear the old blood.' } end

  local minutes = tonumber(SKIN:GetVariable('WhisperMinutes', '15')) or 15
  interval = math.max(minutes, 0.1) * 60
  math.randomseed(os.time())
  Next()
end

function Next()
  if #quotes > 1 then
    local n = index
    while n == index do n = math.random(#quotes) end
    index = n
  else
    index = 1
  end
  last = os.time()
  SKIN:Bang('!SetVariable', 'Whisper', quotes[index])
  SKIN:Bang('!UpdateMeter', '*')
  SKIN:Bang('!Redraw')
end

function Update()
  if os.time() - last >= interval then Next() end
  return index
end
