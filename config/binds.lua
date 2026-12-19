local mainMod = "SUPER"
local secondMod = "SUPER + SHIFT"
local noctCall = "noctalia msg "
local launchPrefix = "uwsm app -- " -- if you are not using UWSM, make this empty (e.g. "")

-- Bind pelo keycode físico das teclas numéricas (independe do layout do teclado)
-- Digit d -> evdev keycode: 1..9 => 10..18, 0 => 19
local function digitCode(d)
    return "code:" .. (d == 0 and 19 or (9 + d))
end

---------------------------
---- WINDOW MANAGEMENT ----
---------------------------

-- Hyprshot
hl.bind("F9", hl.dsp.exec_cmd("hyprshot -m region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("hyprshot -m output"))

-- Window manipulation
hl.bind(mainMod .. " + Escape",  hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(mainMod .. " + C",       hl.dsp.window.close())
hl.bind(secondMod .. " + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D",       hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + F",       hl.dsp.window.fullscreen())
hl.bind(secondMod .. " + F",     hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + J",       hl.dsp.layout("togglesplit"))

-- Change focus
hl.bind(mainMod .. " + Left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + Right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + Up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + Down",  hl.dsp.focus({ direction = "down" }))
hl.bind("ALT + Tab",           hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + Tab",   hl.dsp.exec_cmd(noctCall .. "window-switcher"))

-- Move active window/tile within the current workspace
hl.bind(secondMod .. " + Left",  hl.dsp.window.move({ direction = "left" }))
hl.bind(secondMod .. " + Right", hl.dsp.window.move({ direction = "right" }))
hl.bind(secondMod .. " + Up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(secondMod .. " + Down",  hl.dsp.window.move({ direction = "down" }))

-- Move active window to monitors (com CONTROL para não conflitar com secondMod + [0-9])
hl.bind(secondMod .. " + CONTROL + " .. digitCode(1), hl.dsp.window.move({ monitor = MONITOR1 }))
hl.bind(secondMod .. " + CONTROL + " .. digitCode(2), hl.dsp.window.move({ monitor = MONITOR2 }))
hl.bind(secondMod .. " + CONTROL + " .. digitCode(3), hl.dsp.window.move({ monitor = MONITOR3 }))
hl.bind(secondMod .. " + CONTROL + mouse_up",         hl.dsp.window.move({ monitor = "-1" }))
hl.bind(secondMod .. " + CONTROL + mouse_down",       hl.dsp.window.move({ monitor = "+1" }))

-- Move active window to adjacent workspaces (per monitor)
hl.bind(secondMod .. " + CONTROL + Right",      hl.dsp.window.move({ workspace = "m+1" }))
hl.bind(secondMod .. " + CONTROL + Left",       hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(secondMod .. " + mouse_up",             hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(secondMod .. " + mouse_down",           hl.dsp.window.move({ workspace = "m+1" }))

-- Move & Resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

------------------
------ ZOOM ------
------------------

local ZOOM_MIN        = 1.0
local ZOOM_MAX        = 3.0
local ZOOM_KEY_STEP   = 0.3   -- passo pelo teclado
local ZOOM_PINCH_SENS = 1.0   -- sensibilidade da pinça (use -1.0 se o sentido ficar invertido)

local zoom_state = 1.0

local function current_zoom()
    local ok, value = pcall(hl.get_config, "cursor:zoom_factor")
    value = ok and tonumber(value) or nil
    if value then
        zoom_state = value
    end
    return zoom_state
end

local function set_zoom(value)
    value = math.max(ZOOM_MIN, math.min(ZOOM_MAX, value))
    if math.abs(value - zoom_state) < 0.01 then
        return
    end
    zoom_state = value
    hl.config({ cursor = { zoom_factor = zoom_state } })
end

local function zoomfunction(delta)
    set_zoom(current_zoom() + delta)
end

-- Teclado: mainMod + / -  (inclui "=" e o teclado numérico)
hl.bind(mainMod .. " + Minus",   function() zoomfunction(-ZOOM_KEY_STEP) end, { repeating = true })
hl.bind(mainMod .. " + Plus",    function() zoomfunction(ZOOM_KEY_STEP) end,  { repeating = true })
hl.bind(mainMod .. " + equal",   function() zoomfunction(ZOOM_KEY_STEP) end,  { repeating = true })
hl.bind(mainMod .. " + code:82", function() zoomfunction(-ZOOM_KEY_STEP) end, { repeating = true })
hl.bind(mainMod .. " + code:86", function() zoomfunction(ZOOM_KEY_STEP) end,  { repeating = true })

-- Voltar ao normal
hl.bind(mainMod .. " + BackSpace", function() set_zoom(1.0) end)

-- Trackpad: Super + pinça, contínuo (afastar = zoom in, aproximar = zoom out)
local pinch_base  = 1.0
local pinch_start = 0.0

hl.gesture({
    fingers = 2,
    direction = "pinch",
    mods = mainMod,
    action = {
        start = function(e)
            pinch_base  = current_zoom()
            pinch_start = e.scale or 0
        end,
        update = function(e)
            local delta = (e.scale or 0) - pinch_start
            set_zoom(pinch_base * (1 + delta * ZOOM_PINCH_SENS))
        end,
        finish = function(e) end,
    },
})

------------------
---- LAUNCHER ----
------------------

hl.bind(mainMod .. " + T",          hl.dsp.exec_cmd(launchPrefix .. TERMINAL))
hl.bind(mainMod .. " + E",          hl.dsp.exec_cmd(launchPrefix .. FILE_MANAGER))
hl.bind(secondMod .. " + C",        hl.dsp.exec_cmd(launchPrefix .. CALCULATOR))
hl.bind("XF86Calculator",           hl.dsp.exec_cmd(launchPrefix .. CALCULATOR))
hl.bind(mainMod .. " + B",          hl.dsp.exec_cmd(launchPrefix .. BROWSER))
hl.bind("CONTROL + SHIFT + Escape", hl.dsp.exec_cmd(launchPrefix .. TERMINAL .. " -e btop"))
hl.bind(mainMod .. " + Z",          hl.dsp.exec_cmd(noctCall .. "settings-toggle"))
hl.bind(mainMod .. " + X",          hl.dsp.exec_cmd(noctCall .. "panel-toggle control-center"))
hl.bind(mainMod .. " + P",          hl.dsp.exec_cmd(noctCall .. "panel-toggle launcher"))
hl.bind(mainMod .. " + period",     hl.dsp.exec_cmd(noctCall .. "panel-toggle launcher /emo"))
hl.bind(mainMod .. " + L",          hl.dsp.exec_cmd(noctCall .. "session lock"))
hl.bind(mainMod .. " + ALT + C",    hl.dsp.exec_cmd(noctCall .. "panel-toggle session"))

---------------------------
---- HARDWARE CONTROLS ----
---------------------------

-- Audio
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(noctCall .. "volume-up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(noctCall .. "volume-down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd(noctCall .. "volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd(noctCall .. "mic-mute"),    { locked = true })

-- Media
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(noctCall .. "media toggle"),   { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(noctCall .. "media toggle"),   { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(noctCall .. "media next"),     { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(noctCall .. "media previous"), { locked = true })

-- Brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(noctCall .. "brightness-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(noctCall .. "brightness-down"), { locked = true, repeating = true })

-------------------
---- UTILITIES ----
-------------------

-- Screen Capture
hl.bind(secondMod .. " + P",   hl.dsp.exec_cmd("hyprpicker -a -n"))
hl.bind("Print",               hl.dsp.exec_cmd(noctCall .. "screenshot-region"))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd(noctCall .. "screenshot-fullscreen"))

-- Theming and Wallpaper
hl.bind(secondMod .. " + W", hl.dsp.exec_cmd(noctCall .. "panel-toggle wallpaper"))

-- Clipboard
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(noctCall .. "panel-toggle clipboard"))

-- Notifications
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(noctCall .. "panel-toggle control-center notifications"))

-------------------------------
---- WORKSPACES & MONITORS ----
-------------------------------

-- Focus on monitors (com CONTROL para não conflitar com mainMod + [0-9])
hl.bind(mainMod .. " + CONTROL + " .. digitCode(1), hl.dsp.focus({ monitor = MONITOR1 }))
hl.bind(mainMod .. " + CONTROL + " .. digitCode(2), hl.dsp.focus({ monitor = MONITOR2 }))
hl.bind(mainMod .. " + CONTROL + " .. digitCode(3), hl.dsp.focus({ monitor = MONITOR3 }))

-- Switch workspaces with mainMod + [0-9] & move active window with secondMod + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. digitCode(key),         hl.dsp.focus({ workspace = i }))
    hl.bind(secondMod .. " + " .. digitCode(key),       hl.dsp.window.move({ workspace = i }))
    hl.bind(secondMod .. " + ALT + " .. digitCode(key), hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Move to adjacent workspaces and next empty on a given monitor
hl.bind(mainMod .. " + CONTROL + Right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + Left",  hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + Down",  hl.dsp.focus({ workspace = "emptym" }))

-- Scroll through existing workspaces (descer = próxima, subir = anterior)
hl.bind(mainMod .. " + mouse_down",           hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + mouse_up",             hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + mouse_up",   hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + mouse_down", hl.dsp.focus({ workspace = "m+1" }))

-- Special workspace (scratchpad)
hl.bind(secondMod .. " + S", hl.dsp.window.move({ workspace = "special" }))
hl.bind(mainMod .. " + S",   hl.dsp.workspace.toggle_special())
