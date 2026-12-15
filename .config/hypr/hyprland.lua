local config = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"
local function quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end
local desktop = quote(config .. "/workstation/desktop") .. " "
local dsp = hl.dsp

-- The manual trial can be launched with the X11 session's GTK environment.
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("XDG_SESSION_TYPE", "wayland")

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.config({
    general = {
        layout = "master", gaps_in = 5, gaps_out = 10, border_size = 2,
        col = { active_border = "rgb(d28b96)", inactive_border = "rgb(3b362e)" },
    },
    master = { new_status = "slave", mfact = 0.55 },
    decoration = {
        rounding = 7, blur = { enabled = false }, shadow = { enabled = false },
    },
    input = {
        kb_options = "caps:swapescape,altwin:menu_win",
        touchpad = { tap_to_click = true, disable_while_typing = true, natural_scroll = true },
    },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
})
hl.curve("desk", { type = "bezier", points = { { 0.2, 0.8 }, { 0.2, 1.0 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 2.5, bezier = "desk" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "desk" })

hl.on("hyprland.start", function()
    hl.exec_cmd(desktop .. "session")
end)
hl.on("monitor.added", function()
    hl.exec_cmd(quote(config .. "/workstation/wallpaper") .. " refresh")
end)

local function command(keys, arguments, options)
    hl.bind(keys, dsp.exec_cmd(desktop .. arguments), options or {})
end

hl.window_rule({
    match = { class = "hypr-workstation-scratch" },
    workspace = "special:scratch silent", float = true, center = true,
    size = { "monitor_w * 0.65", "monitor_h * 0.60" },
})

local function set_layout(layout, orientation)
    local workspace = hl.get_active_workspace()
    if not workspace then return end
    hl.workspace_rule({
        workspace = tostring(workspace.id), layout = layout,
        layout_opts = orientation and { orientation = orientation } or nil,
    })
end

local function cycle_layout()
    local workspace = hl.get_active_workspace()
    if workspace then set_layout(workspace.tiled_layout == "monocle" and "master" or "monocle") end
end

local commands = {
    ["SUPER + F1"] = "tools", ["SUPER + F10"] = "disks",
    ["SUPER + F11"] = "terminal", ["SUPER + Return"] = "terminal",
    ["SUPER + F12"] = "launcher", ["SUPER + P"] = "launcher",
    ["ALT + Space"] = "run", ["SUPER + Z"] = "emoji",
    ["SUPER + A"] = "android", ["SUPER + E"] = "app thunar",
    ["SUPER + W"] = "app brave", ["SUPER + SHIFT + W"] = "app firefox",
    ["SUPER + X"] = "android-helper scrcpy.sh",
    ["SUPER + SHIFT + X"] = "android-helper adbOverWifi.sh",
    ["SUPER + SHIFT + E"] = "power", ["SUPER + CTRL + L"] = "lock",
    ["SUPER + B"] = "bar", ["SUPER + V"] = "clipboard",
    ["SUPER + CTRL + Space"] = "windows",
    ["Print"] = "screenshot full", ["SUPER + Print"] = "screenshot",
    ["XF86Tools"] = "app spotify", ["XF86Mail"] = "mail",
    ["XF86HomePage"] = "app dropbox", ["XF86Calculator"] = "app galculator",
    ["XF86AudioStop"] = "app playerctl stop", ["XF86AudioPrev"] = "app playerctl previous",
    ["XF86AudioPlay"] = "app playerctl play-pause", ["XF86AudioNext"] = "app playerctl next",
}
for keys, arguments in pairs(commands) do command(keys, arguments) end
local repeat_control = { repeating = true, locked = true }
command("XF86AudioMute", "volume mute", { locked = true })
command("XF86AudioRaiseVolume", "volume up", repeat_control)
command("XF86AudioLowerVolume", "volume down", repeat_control)
command("XF86MonBrightnessUp", "brightness up", repeat_control)
command("XF86MonBrightnessDown", "brightness down", repeat_control)
command("SUPER + ALT + Up", "brightness up", repeat_control)
command("SUPER + ALT + Down", "brightness down", repeat_control)

command("SUPER + ALT + 1", "zed-dev")
command("SUPER + ALT + 2", "terminal-dev")
command("SUPER + ALT + 3", "brave-dev")

command("SUPER + grave", "scratch")
hl.bind("SUPER + J", dsp.layout("cyclenext"))
hl.bind("SUPER + K", dsp.layout("cycleprev"))
hl.bind("SUPER + H", dsp.layout("mfact -0.05"))
hl.bind("SUPER + L", dsp.layout("mfact +0.05"))
hl.bind("SUPER + I", dsp.layout("addmaster"))
hl.bind("SUPER + D", dsp.layout("removemaster"))
hl.bind("SUPER + SHIFT + Return", dsp.layout("swapwithmaster master"))
hl.bind("SUPER + SHIFT + C", dsp.window.close())
hl.bind("SUPER + SHIFT + Space", dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + SHIFT + F", dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind("SUPER + Tab", dsp.focus({ workspace = "previous" }))
hl.bind("SUPER + T", function() set_layout("master", "left") end)
hl.bind("SUPER + C", function() set_layout("master", "center") end)
hl.bind("SUPER + M", function() set_layout("monocle") end)
hl.bind("SUPER + Space", cycle_layout)
hl.bind("SUPER + CTRL + comma", cycle_layout)
hl.bind("SUPER + CTRL + period", cycle_layout)

hl.bind("SUPER + mouse:272", dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", dsp.window.resize(), { mouse = true })
hl.bind("SUPER + mouse:274", dsp.window.float({ action = "toggle" }))

for key, monitor in pairs({ comma = "left", period = "right" }) do
    hl.bind("SUPER + " .. key, dsp.focus({ monitor = monitor }))
    hl.bind("SUPER + SHIFT + " .. key, dsp.window.move({ monitor = monitor, follow = false }))
end
for index = 1, 9 do
    local workspace = tostring(index)
    hl.bind("SUPER + " .. workspace, dsp.focus({ workspace = workspace }))
    hl.bind("SUPER + SHIFT + " .. workspace, dsp.window.move({ workspace = workspace, follow = false }))
end

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
for direction, arguments in pairs({ up = "windows", down = "scratch" }) do
    hl.gesture({
        fingers = 4, direction = direction,
        action = {
            finish = function(event)
                if not event.cancelled then hl.exec_cmd(desktop .. arguments) end
            end,
        },
    })
end
