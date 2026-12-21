------------------------------
---------- MONITORES ---------
------------------------------

hl.monitor({ output = "eDP-1",    mode = "1920x1080@60", position = "auto", scale = "1.25" })
hl.monitor({ output = "DP-6",     mode = "preferred",    position = "auto", scale = "1", bitdepth = 10 })
hl.monitor({ output = "HDMI-A-1", mode = "preferred",    position = "auto", scale = "1" })

-- Opcional: evita mostrar o fundo padrão do Hyprland enquanto o Noctalia redesenha
-- (descomente se o fundo padrão aparecer durante o bug)
-- hl.config({ misc = { force_default_wallpaper = 0, disable_hyprland_logo = true } })

------------------------------
------ CLAMSHELL MODE --------
------------------------------

local LAPTOP   = "eDP-1"
local LID_FILE = "/proc/acpi/button/lid/LID0/state"

local last_lid_closed = nil
local last_external = nil
local moved_ids = {}
local restore_focus_id = nil
local laptop_enabled = true

local function log(msg)
    local f = io.open("/tmp/clamshell.log", "a")
    if f then
        f:write(os.date("%H:%M:%S") .. " " .. msg .. "\n")
        f:close()
    end
end

local function lid_is_closed()
    -- 1) arquivo do ACPI, se existir
    local file = io.open(LID_FILE, "r")
    if file then
        local state = file:read("*a")
        file:close()
        return state:match("closed") ~= nil
    end

    -- 2) alternativa: perguntar ao systemd-logind
    if not io.popen then
        return false
    end
    local p = io.popen("busctl get-property org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager LidClosed 2>/dev/null")
    if not p then
        return false
    end
    local out = p:read("*a") or ""
    p:close()
    return out:match("true") ~= nil
end

-- devolve o nome do primeiro monitor que não é o do notebook (ou nil)
local function external_monitor()
    for _, monitor in ipairs(hl.get_monitors()) do
        if monitor.name ~= LAPTOP then
            return monitor.name
        end
    end
    return nil
end

-- só mexe na tela do notebook quando o estado realmente muda
local function enable_laptop_screen()
    if laptop_enabled then
        return
    end
    laptop_enabled = true
    hl.monitor({
        output = LAPTOP,
        mode = "1920x1080@60",
        position = "auto",
        scale = "1.25",
        disabled = false,
    })
end

local function disable_laptop_screen()
    if not laptop_enabled then
        return
    end
    laptop_enabled = false
    hl.monitor({ output = LAPTOP, disabled = true })
end

local function move_laptop_workspaces_to_external(ext)
    moved_ids = {}
    restore_focus_id = nil

    -- guarda a workspace que você estava usando no notebook
    local mon = hl.get_active_monitor()
    local active = hl.get_active_workspace()
    if mon and mon.name == LAPTOP and active then
        restore_focus_id = active.id
    end

    for _, w in ipairs(hl.get_workspaces()) do
        if w.id > 0 and w.monitor and w.monitor.name == LAPTOP then
            log("movendo workspace " .. tostring(w.id) .. " para " .. tostring(ext))
            table.insert(moved_ids, w.id)
            hl.dispatch(hl.dsp.workspace.move({
                workspace = w.id,
                monitor = ext,
            }))
        end
    end

    -- deixa essa workspace visível no monitor externo
    if restore_focus_id then
        hl.dispatch(hl.dsp.focus({ workspace = restore_focus_id }))
    end
end

local function restore_workspaces_to_laptop()
    if #moved_ids == 0 then
        return
    end

    local ids = moved_ids
    local focus_id = restore_focus_id
    moved_ids = {}
    restore_focus_id = nil

    -- pequeno atraso para a tela do notebook terminar de ligar
    hl.timer(function()
        for _, id in ipairs(ids) do
            hl.dispatch(hl.dsp.workspace.move({
                workspace = id,
                monitor = LAPTOP,
            }))
        end
        if focus_id then
            hl.dispatch(hl.dsp.focus({ workspace = focus_id }))
        end
    end, { timeout = 300, type = "oneshot" })
end

local function update_clamshell(lid_closed, ext)
    log("lid_closed=" .. tostring(lid_closed) .. " ext=" .. tostring(ext))

    if ext and lid_closed then
        move_laptop_workspaces_to_external(ext)
        disable_laptop_screen()
    else
        enable_laptop_screen()
        if not ext then
            restore_workspaces_to_laptop()
        end
    end
end

-- verifica tampa e monitor externo a cada 1 s
hl.timer(function()
    local ext = external_monitor() or false
    -- a tampa só importa quando há monitor externo
    local lid = ext and lid_is_closed() or false

    if lid ~= last_lid_closed or ext ~= last_external then
        last_lid_closed = lid
        last_external = ext
        update_clamshell(lid, ext)
    end
end, { timeout = 1000, type = "repeat" })
-- estado inicial
update_clamshell(lid_is_closed(), external_monitor())