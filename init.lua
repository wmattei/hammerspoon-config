-- Build ratios from 0.30 to 0.70 in steps of 0.025
local ratios = {}
for r = 0.30, 0.7001, 0.025 do  -- 0.7001 ensures 0.70 is included
    table.insert(ratios, tonumber(string.format("%.3f", r)))
end

-- Start at 0.50 (middle-ish) → find closest index
local index = math.floor(#ratios / 2)

local function getTwoMainWindowsOnScreen()
  local focused = hs.window.focusedWindow()
  if not focused then return nil, nil end

  local screen = focused:screen()
  local screenFrame = screen:frame()
  local all = hs.window.visibleWindows()
  
  local candidates = {}
  local focusedIndex = nil
  
  for i, w in ipairs(all) do
    if w == focused then
      focusedIndex = i
    end
  end
  
  for i, w in ipairs(all) do
    if w:isStandard() and w:screen() == screen and w ~= focused then
      local winFrame = w:frame()
      
      local x1 = math.max(screenFrame.x, winFrame.x)
      local y1 = math.max(screenFrame.y, winFrame.y)
      local x2 = math.min(screenFrame.x + screenFrame.w, winFrame.x + winFrame.w)
      local y2 = math.min(screenFrame.y + screenFrame.h, winFrame.y + winFrame.h)
      
      local w_intersect = x2 - x1
      local h_intersect = y2 - y1
      
      if w_intersect > 0 and h_intersect > 0 then
        local area = w_intersect * h_intersect
        local stackOrder = i
        table.insert(candidates, {
          window = w,
          area = area,
          stackOrder = stackOrder
        })
      end
    end
  end

  if #candidates == 0 then return nil, nil end

  table.sort(candidates, function(a, b)
    if a.stackOrder ~= b.stackOrder then
      return a.stackOrder < b.stackOrder
    end
    return a.area > b.area
  end)

  return focused, candidates[1].window
end

local function applyLayout()
  local focused, other = getTwoMainWindowsOnScreen()
  if not focused or not other then return end

  local screenFrame = focused:screen():frame()
  local ratio = ratios[index]
  local focusedFrame = focused:frame()
  
  local focusedCenterX = focusedFrame.x + focusedFrame.w / 2
  local screenCenterX = screenFrame.x + screenFrame.w / 2
  
  local focusedOnLeft = focusedCenterX < screenCenterX
  
  local leftWidth = screenFrame.w * ratio
  local leftWin, rightWin
  
  if focusedOnLeft then
    leftWin = focused
    rightWin = other
  else
    leftWin = other
    rightWin = focused
  end

  leftWin:setFrame({
    x = screenFrame.x,
    y = screenFrame.y,
    w = leftWidth,
    h = screenFrame.h,
  })

  rightWin:setFrame({
    x = screenFrame.x + leftWidth,
    y = screenFrame.y,
    w = screenFrame.w - leftWidth,
    h = screenFrame.h,
  })

  focused:raise()
  other:raise()
end

local function applyQuickSplit(putFocusedOnLeft)
  local focused, other = getTwoMainWindowsOnScreen()
  if not focused or not other then return end

  local screenFrame = focused:screen():frame()
  local halfWidth = screenFrame.w / 2
  local leftWin, rightWin

  if putFocusedOnLeft then
    leftWin = focused
    rightWin = other
  else
    leftWin = other
    rightWin = focused
  end

  leftWin:setFrame({
    x = screenFrame.x,
    y = screenFrame.y,
    w = halfWidth,
    h = screenFrame.h,
  })

  rightWin:setFrame({
    x = screenFrame.x + halfWidth,
    y = screenFrame.y,
    w = halfWidth,
    h = screenFrame.h,
  })

  focused:raise()
  other:raise()
end

-- CMD + Control + Left  → left side gets narrower
hs.hotkey.bind({"cmd", "control"}, "Left", function()
  index = index - 1
  if index < 1 then index = 1 end
  local ratio = ratios[index]
  local ratioRight = (1 - ratio) * 100
  local ratioLeft = ratio * 100
  hs.alert.show(string.format("%.1f%%/%.1f%%", ratioRight, ratioLeft))
  applyLayout()
end)

-- CMD + Control + Right → left side gets wider
hs.hotkey.bind({"cmd", "control"}, "Right", function()
  index = index + 1
  if index > #ratios then index = #ratios end
  local ratio = ratios[index]
  local ratioRight = (1 - ratio) * 100
  local ratioLeft = ratio * 100
  hs.alert.show(string.format("%.1f%%/%.1f%%", ratioRight, ratioLeft))
  applyLayout()
end)

-- CMD + Control + Option + Left → quick split (focused on left)
hs.hotkey.bind({"cmd", "control", "alt"}, "Left", function()
  index = math.floor(#ratios / 2)
  applyQuickSplit(true)
  hs.alert.show("50%/50%")
end)

-- CMD + Control + Option + Right → quick split (focused on right)
hs.hotkey.bind({"cmd", "control", "alt"}, "Right", function()
  index = math.floor(#ratios / 2)
  applyQuickSplit(false)
  hs.alert.show("50%/50%")
end)

-- CMD + Up → fill focused window
hs.hotkey.bind({"cmd", "control"}, "Up", function()
  local focused = hs.window.focusedWindow()
  if not focused then return end
  
  local screen = focused:screen()
  local screenFrame = screen:frame()
  
  focused:setFrame({
    x = screenFrame.x,
    y = screenFrame.y,
    w = screenFrame.w,
    h = screenFrame.h,
  })
  
  focused:raise()
end)