-- Yharnam \ Clock
-- Sets #Phase# (the phase of the hunt) and #DateLine# ("Thursday, the Third of December").

local ORDINALS = {
  'First', 'Second', 'Third', 'Fourth', 'Fifth', 'Sixth', 'Seventh', 'Eighth', 'Ninth', 'Tenth',
  'Eleventh', 'Twelfth', 'Thirteenth', 'Fourteenth', 'Fifteenth', 'Sixteenth', 'Seventeenth',
  'Eighteenth', 'Nineteenth', 'Twentieth', 'Twenty-First', 'Twenty-Second', 'Twenty-Third',
  'Twenty-Fourth', 'Twenty-Fifth', 'Twenty-Sixth', 'Twenty-Seventh', 'Twenty-Eighth',
  'Twenty-Ninth', 'Thirtieth', 'Thirty-First'
}
local DAYS = { 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday' }
local MONTHS = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December' }

local shown = ''

local function phaseFor(hour)
  if hour >= 5 and hour < 12 then return 'Daybreak' end
  if hour >= 12 and hour < 17 then return 'Evening' end
  if hour >= 17 and hour < 22 then return 'Night' end
  return 'Blood Moon'
end

function Initialize()
  shown = ''
end

function Update()
  local t = os.date('*t')
  local phase = phaseFor(t.hour)
  local dateLine = DAYS[t.wday] .. ', the ' .. ORDINALS[t.day] .. ' of ' .. MONTHS[t.month]
  local key = phase .. '|' .. dateLine
  if key ~= shown then
    SKIN:Bang('!SetVariable', 'Phase', phase)
    SKIN:Bang('!SetVariable', 'DateLine', dateLine)
    shown = key
  end
  return phase
end
