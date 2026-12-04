-- Yharnam \ Icons
-- Swaps a drawn icon or bar for your own image when the file exists in @Resources\Images.
-- Measure options:  IconN=DrawnMeter|ImageMeter|file.png[|ExtraMeterToShow]
-- (the optional fourth meter is the clipping mask used by textured bars)

local done = false

local function split(spec)
  local parts = {}
  for part in string.gmatch(spec, '[^|]+') do
    table.insert(parts, (part:gsub('^%s+', ''):gsub('%s+$', '')))
  end
  return parts
end

function Update()
  if done then return 0 end
  done = true
  local folder = SKIN:GetVariable('@') .. 'Images\\'
  local swapped = 0
  local i = 1
  while true do
    local spec = SELF:GetOption('Icon' .. i, '')
    if spec == '' then break end
    local p = split(spec)
    if #p >= 3 then
      local file = io.open(folder .. p[3], 'rb')
      if file then
        file:close()
        SKIN:Bang('!SetOption', p[2], 'ImageName', folder .. p[3])
        SKIN:Bang('!HideMeter', p[1])
        if p[4] then SKIN:Bang('!ShowMeter', p[4]) end
        SKIN:Bang('!ShowMeter', p[2])
        swapped = swapped + 1
      end
    end
    i = i + 1
  end
  if swapped > 0 then
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
  end
  return swapped
end
