-- Yharnam \ Blood Pool
-- A pool of blood along the bottom of every monitor, behind the (transparent) taskbar.
-- Its surface moves with whatever is playing. The 24 audio bands are grouped into six layers,
-- each a wave shorter and faster than the last:
--   sub-bass -> long swells   bass -> rollers   low mids -> waves
--   mids -> sharp chop   upper mids -> fine chop   highs -> ripples
-- Loud music adds cross-moving short waves that interfere, so the surface turns choppy.
-- Kick drums drop wide splashes, snares drop small ones. With no sound it settles into a slow swell.

local W, H, rest, step, n = 1920, 66, 21, 20, 96
local bands, nb, level = {}, 24, nil
local t, dt, strength = 0, 0.033, 1
local kickAvg, snareAvg, lastKick, lastSnare = 0, 0, -10, -10
local ripples = {}
local ys, yb = {}, {}
local frame = 0

-- Band ranges for the six layers (24 log-spaced bands, 30 Hz to 14 kHz).
local GROUPS = { { 0, 2 }, { 3, 5 }, { 6, 9 }, { 10, 13 }, { 14, 17 }, { 18, 23 } }
-- Per layer: wavenumber (2*pi / wavelength in px), speed, resting amplitude, amplitude per unit of band level,
-- and whether the crest is sharpened. Longest wave about 900 px, shortest about 70 px.
local LAYERS = {
  { k = 0.007, w = 1.3, base = 1.2, gain = 6.0, sharp = false, phase = 0.0 },
  { k = 0.014, w = 2.0, base = 0.8, gain = 5.0, sharp = false, phase = 1.3 },
  { k = 0.026, w = 2.9, base = 0.5, gain = 4.2, sharp = false, phase = 2.1 },
  { k = 0.045, w = 4.1, base = 0.3, gain = 3.6, sharp = true, phase = 0.7 },
  { k = 0.066, w = 5.6, base = 0.0, gain = 3.0, sharp = true, phase = 2.9 },
  { k = 0.090, w = 7.4, base = 0.0, gain = 2.4, sharp = true, phase = 4.2 },
}
-- Chop: short waves moving in both directions; they only appear when the music is loud.
local CHOP = {
  { k = 0.083, w = 6.3, amp = 1.0, phase = 0.4 },
  { k = 0.097, w = -7.1, amp = 0.8, phase = 1.9 },
  { k = 0.061, w = -5.2, amp = 0.9, phase = 3.3 },
  { k = 0.074, w = 8.0, amp = 0.6, phase = 5.1 },
}

local function num(s, default) return tonumber(s) or default end
local function var(name, default) return num(SKIN:ReplaceVariables('#' .. name .. '#'), default) end

function Initialize()
  nb = num(SELF:GetOption('Bands', '24'), 24)
  for i = 0, nb - 1 do bands[i] = SKIN:GetMeasure('MeasureBand' .. i) end
  level = SKIN:GetMeasure('MeasureLevel')
  dt = var('PoolUpdateMs', 40) / 1000
  strength = var('PoolStrength', 1)
  local headroom = var('PoolHeadroom', 18)

  -- Span the whole virtual screen, sitting on the primary monitor's taskbar.
  local vx, vw = var('VSCREENAREAX', 0), var('VSCREENAREAWIDTH', 1920)
  local sy, sh = var('PSCREENAREAY', 0), var('PSCREENAREAHEIGHT', 1080)
  local wy, wh = var('PWORKAREAY', 0), var('PWORKAREAHEIGHT', 1032)
  local bar = (sy + sh) - (wy + wh)
  if bar < 16 then bar = 48 end -- taskbar hidden or not at the bottom

  W = vw
  H = bar + headroom
  rest = headroom + var('PoolLevel', 3)
  n = math.ceil(W / step)
  SKIN:Bang('!Move', tostring(vx), tostring(sy + sh - H))
  math.randomseed(os.time())
end

local function avg(first, last)
  local sum, count = 0, 0
  for i = first, math.min(last, nb - 1) do
    local m = bands[i]
    if m then sum = sum + m:GetValue() end
    count = count + 1
  end
  return count > 0 and sum / count or 0
end

-- Smooth curve through the points (Catmull-Rom as cubic Bezier segments).
local function curve(pts, out)
  local f = string.format
  out[#out + 1] = f('0,%.1f', pts[0])
  for k = 0, n - 1 do
    local x0, x1 = k * step, (k + 1) * step
    local yPrev = pts[math.max(k - 1, 0)]
    local yNext = pts[math.min(k + 2, n)]
    out[#out + 1] = f('CurveTo %d,%.1f,%.1f,%.1f,%.1f,%.1f',
      x1, pts[k + 1],
      x0 + step / 3, pts[k] + (pts[k + 1] - yPrev) / 6,
      x1 - step / 3, pts[k + 1] - (yNext - pts[k]) / 6)
  end
  return out
end

local function splash(width, amount)
  ripples[#ripples + 1] = { x = math.random() * W, t0 = t, a = amount * strength, w = width }
  if #ripples > 16 then table.remove(ripples, 1) end
end

function Update()
  t = t + dt
  frame = frame + 1
  local g = {}
  for i, r in ipairs(GROUPS) do g[i] = avg(r[1], r[2]) end
  local rms = level and level:GetValue() or 0

  -- Kick: sub-bass and bass jump above their running average. Snare: the mids do.
  local kick = (g[1] + g[2]) / 2
  local snare = g[4]
  kickAvg = kickAvg + (kick - kickAvg) * 0.08
  snareAvg = snareAvg + (snare - snareAvg) * 0.1
  if kick > 0.3 and kick - kickAvg > 0.12 and t - lastKick > 0.22 then
    lastKick = t
    splash(45, 4 + 12 * kick)
  end
  if snare > 0.3 and snare - snareAvg > 0.1 and t - lastSnare > 0.15 then
    lastSnare = t
    splash(22, 2 + 6 * snare)
  end
  for i = #ripples, 1, -1 do
    if t - ripples[i].t0 > 2 then table.remove(ripples, i) end
  end

  -- Quiet and no splashes: the idle swell is slow, so redraw only every fourth frame to save CPU.
  if rms < 0.02 and kick < 0.02 and #ripples == 0 and frame % 4 ~= 0 then return rms end

  local sin, cos, exp, pi, max = math.sin, math.cos, math.exp, math.pi, math.max
  local amp, ks, ws, ph, sharp = {}, {}, {}, {}, {}
  for i, L in ipairs(LAYERS) do
    amp[i] = (L.base + L.gain * g[i] + (i <= 2 and 2 * rms or 0)) * strength
    ks[i], ws[i], ph[i], sharp[i] = L.k, L.w, L.phase, L.sharp
  end
  -- Chop grows with loudness above a threshold, so quiet music stays smooth.
  local loud = max(0, rms - 0.22)
  local chop = 9 * loud * strength
  local top = 1
  local bottom = math.min(H - 4, rest + 9) -- never drain the pool from under the icons

  for k = 0, n do
    local x = k * step
    local y = rest
    for i = 1, #LAYERS do
      local s = sin(x * ks[i] - t * ws[i] + ph[i])
      if sharp[i] then
        local c = 0.5 + 0.5 * s
        s = 2 * c * c - 1 -- pointed crests, broad troughs
      end
      y = y - amp[i] * s
    end
    if chop > 0.05 then
      for _, C in ipairs(CHOP) do
        local c = 0.5 + 0.5 * sin(x * C.k - t * C.w + C.phase)
        y = y - chop * C.amp * (2 * c * c - 1)
      end
    end
    for _, r in ipairs(ripples) do
      local age = t - r.t0
      local fade = exp(-2.2 * age) * r.a
      local front = 380 * age
      local w = r.w
      local d1, d2 = x - (r.x - front), x - (r.x + front)
      if d1 > -w and d1 < w then y = y - fade * 0.5 * (1 + cos(pi * d1 / w)) end
      if d2 > -w and d2 < w then y = y - fade * 0.5 * (1 + cos(pi * d2 / w)) end
      if age < 0.3 then
        local d, cw = x - r.x, w * 0.6
        if d > -cw and d < cw then y = y - r.a * 1.3 * (1 - age / 0.3) * 0.5 * (1 + cos(pi * d / cw)) end
      end
    end
    -- Chop mostly rises above the waterline: keep troughs at a third of the crest height.
    if y > rest then y = rest + (y - rest) * 0.35 end
    if y < top then y = top elseif y > bottom then y = bottom end
    ys[k] = y

    -- The back wave: a little higher, smoother and out of phase, for depth.
    local b = rest - 3
      - (amp[1] * 0.8 + 1) * sin(x * 0.0065 + t * 1.2 + 2.1)
      - amp[3] * 0.6 * sin(x * 0.017 - t * 2.1)
    if b < top then b = top elseif b > bottom then b = bottom end
    yb[k] = b
  end

  local surface = table.concat(curve(ys, {}), ' | ')
  local tail = string.format(' | LineTo %d,%d | LineTo 0,%d | ClosePath 1', W, H, H)
  SKIN:Bang('!SetOption', 'MeterPool', 'Surface', surface)
  SKIN:Bang('!SetOption', 'MeterPool', 'BodyPath', surface .. tail)
  SKIN:Bang('!SetOption', 'MeterPool', 'BackPath', table.concat(curve(yb, {}), ' | ') .. tail)
  -- The meter only redraws when told to (UpdateDivider=-1), so idle frames cost almost nothing.
  SKIN:Bang('!UpdateMeter', 'MeterPool')
  SKIN:Bang('!Redraw')
  return rms
end
