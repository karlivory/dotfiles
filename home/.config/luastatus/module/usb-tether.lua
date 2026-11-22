package.path = package.path .. ";" .. os.getenv("HOME") .. "/.config/themes/luastatus/?.lua"
local color = require("color")

local PERIOD = 3

-- Network drivers used by USB tethering.
local drivers = { cdc_ncm = true, cdc_ether = true, rndis_host = true, ipheth = true }

-- Link speeds (Mbps) at or below this are flagged: a USB 2.0 link caps tethering at ~350 Mbps.
local SLOW = 480

local function read(path)
  local f = io.open(path, 'r')
  if not f then return nil end
  local s = f:read('*a')
  f:close()
  return s
end

local function find_tether()
  for line in io.lines('/proc/net/dev') do
    local iface = line:match('^%s*(%S+):')
    if iface and iface ~= 'lo' then
      local base = '/sys/class/net/' .. iface
      local driver = (read(base .. '/device/uevent') or ''):match('DRIVER=(%S+)')
      if driver and drivers[driver] then
        local up = (read(base .. '/operstate') or ''):match('^up')
        local speed = tonumber(read(base .. '/device/../speed'))
        return up, speed
      end
    end
  end
end

local function format_speed(mbps)
  if not mbps then return '?' end
  if mbps >= 1000 then return string.format('%gG', mbps / 1000) end
  return string.format('%dM', mbps)
end

widget = {
  plugin = 'timer',
  opts = { period = PERIOD },
  cb = function()
    local up, speed = find_tether()
    if up == nil then return "" end -- no USB tether: hide the widget
    local ic, fg_bg
    if not up then
      ic, fg_bg = color.warn_fg .. color.warn_bg, color.warn_fg .. color.warn_bg
      return color.sep .. ic .. ' usb ' .. fg_bg .. ' down '
    end
    if speed and speed <= SLOW then
      ic, fg_bg = color.warn_fg .. color.warn_bg, color.warn_fg .. color.warn_bg
    else
      ic, fg_bg = color.col1_ic_fg .. color.col1_ic_bg, color.col1_fg .. color.col1_bg
    end
    return color.sep .. ic .. ' usb ' .. fg_bg .. ' ' .. format_speed(speed) .. ' '
  end
}
