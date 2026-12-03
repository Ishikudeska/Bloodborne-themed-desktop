-- Yharnam \ Moon
-- Works out the real phase of the moon and redraws [MeterMoon] to match.
-- Around the full moon it turns to blood.

local SYNODIC = 29.530588853      -- days from one new moon to the next
local KNOWN_NEW = 947182440       -- a new moon: 2000-01-06 18:14 UTC, as Unix time

local NAMES = { 'New Moon', 'Waxing Crescent', 'First Quarter', 'Waxing Gibbous',
                'Blood Moon', 'Waning Gibbous', 'Last Quarter', 'Waning Crescent' }

-- Craters as offsets from the centre and radius, in units of the moon's radius.
local CRATERS = { { -0.32, -0.25, 0.16 }, { 0.18, 0.32, 0.21 }, { 0.36, -0.36, 0.11 },
                  { -0.11, 0.43, 0.09 }, { -0.43, 0.18, 0.11 }, { 0.07, -0.04, 0.07 } }

local cx, cy, r

local function f(n) return string.format('%.2f', n) end

local function rgb(name, fallback)
  return SKIN:GetVariable(name, fallback)
end

function Initialize()
  cx = tonumber(SKIN:GetVariable('CX', '110')) or 110
  cy = tonumber(SKIN:GetVariable('CY', '84')) or 84
  r = tonumber(SKIN:GetVariable('R', '56')) or 56
end

function Update()
  local days = (os.time() - KNOWN_NEW) / 86400
  local age = days % SYNODIC
  local p = age / SYNODIC                          -- 0 = new, 0.5 = full
  local illum = (1 - math.cos(2 * math.pi * p)) / 2
  local sector = math.floor(p * 8 + 0.5) % 8 + 1
  local name = NAMES[sector]
  local isBlood = (sector == 5)

  -- Which half is lit: waxing lights the right side in the northern hemisphere.
  local waxing = p < 0.5
  local south = string.lower(SKIN:GetVariable('Hemisphere', 'North')) == 'south'
  local rightLit = (waxing and not south) or (not waxing and south)

  local tx = math.max(r * math.abs(math.cos(2 * math.pi * p)), 0.05)
  local halfX = rightLit and cx or (cx - r - 1)
  local op = (illum < 0.5) and 'Exclude' or 'Union'

  local lit, shadeHi, shadeLo, crater, halo
  if isBlood then
    lit = rgb('BloodMoon', '200,64,54')
    shadeHi, shadeLo = '232,110,92', '120,26,24'
    crater = '70,10,10,60'
    halo = lit
  else
    lit = rgb('Moon', '236,230,214')
    shadeHi, shadeLo = '250,246,236', '196,186,166'
    crater = '60,48,40,45'
    halo = lit
  end
  local haloAlpha = math.floor(14 + 56 * illum)
  local hr = r + 24

  local M = 'MeterMoon'
  SKIN:Bang('!SetOption', M, 'Shape', 'Ellipse ' .. f(cx) .. ',' .. f(cy) .. ',' .. f(hr) .. ' | Fill RadialGradient Halo | StrokeWidth 0')
  SKIN:Bang('!SetOption', M, 'Halo', '0,0,0,0,' .. f(hr) .. ',' .. f(hr) .. ' | ' .. halo .. ',' .. haloAlpha .. ' ; 0.0 | ' .. halo .. ',' .. haloAlpha .. ' ; ' .. f(r / hr) .. ' | ' .. halo .. ',0 ; 1.0')
  SKIN:Bang('!SetOption', M, 'Shape2', 'Ellipse ' .. f(cx) .. ',' .. f(cy) .. ',' .. f(r) .. ' | Fill Color 24,19,19,235 | StrokeWidth 0')
  SKIN:Bang('!SetOption', M, 'Shape3', 'Ellipse ' .. f(cx) .. ',' .. f(cy) .. ',' .. f(r) .. ' | Fill RadialGradient Shade | StrokeWidth 0')
  SKIN:Bang('!SetOption', M, 'Shade', f(-r * 0.25) .. ',' .. f(-r * 0.28) .. ',0,0,' .. f(r * 1.35) .. ',' .. f(r * 1.35) .. ' | ' .. shadeHi .. ',255 ; 0.0 | ' .. shadeLo .. ',255 ; 1.0')
  SKIN:Bang('!SetOption', M, 'Shape4', 'Rectangle ' .. f(halfX) .. ',' .. f(cy - r - 1) .. ',' .. f(r + 1) .. ',' .. f(2 * r + 2) .. ' | StrokeWidth 0')
  SKIN:Bang('!SetOption', M, 'Shape5', 'Ellipse ' .. f(cx) .. ',' .. f(cy) .. ',' .. f(tx) .. ',' .. f(r) .. ' | StrokeWidth 0')
  SKIN:Bang('!SetOption', M, 'Shape6', 'Combine Shape3 | Intersect Shape4 | ' .. op .. ' Shape5')
  for i, c in ipairs(CRATERS) do
    SKIN:Bang('!SetOption', M, 'Shape' .. (6 + i), 'Ellipse ' .. f(cx + c[1] * r) .. ',' .. f(cy + c[2] * r) .. ',' .. f(c[3] * r) .. ' | Fill Color ' .. crater .. ' | StrokeWidth 0')
  end
  SKIN:Bang('!SetOption', M, 'Shape13', 'Ellipse ' .. f(cx) .. ',' .. f(cy) .. ',' .. f(r) .. ' | Fill Color 0,0,0,0 | StrokeWidth 1 | Stroke Color ' .. rgb('Brass', '168,135,90') .. ',110')

  -- Caption under the moon.
  local toFull = ((0.5 - p) % 1) * SYNODIC
  local info
  if isBlood then
    info = 'The moon is close'
  elseif sector == 1 then
    info = 'The night is dark'
  elseif toFull < 1.5 then
    info = string.format('%d%% lit - full tomorrow', math.floor(illum * 100 + 0.5))
  else
    info = string.format('%d%% lit - full in %d days', math.floor(illum * 100 + 0.5), math.floor(toFull + 0.5))
  end
  SKIN:Bang('!SetVariable', 'MoonName', name)
  SKIN:Bang('!SetVariable', 'MoonInfo', info)
  SKIN:Bang('!SetVariable', 'NameColor', isBlood and rgb('BloodLight', '224,62,66') or rgb('Bone', '217,205,180'))
  SKIN:Bang('!UpdateMeter', '*')
  SKIN:Bang('!Redraw')
  return illum
end
