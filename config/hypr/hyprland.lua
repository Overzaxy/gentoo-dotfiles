-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
-- Pantalla del portátil: a la izquierda (el monitor HDMI va a su derecha)
hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "0x0",
    scale    = 1.25,   -- antes "auto" (1.5): todo un poco más pequeño
})

-- Monitor externo HDMI 2K (2560x1440) de 200 Hz.
-- "highrr" = la resolución más alta con la frecuencia más alta que admita el cable/puerto.
-- Va a la DERECHA del portátil.
-- Escala 1: a 27" en 2K se ve bien sin ampliar. vrr = 2 → FreeSync solo en pantalla completa (juegos).
hl.monitor({
    output   = "HDMI-A-1",
    mode     = "highrr",
    position = "1536x0",   -- a la DERECHA del portátil (1920/1.25 = 1536 px lógicos)
    scale    = 1,
    vrr      = 2,
})

-- Cualquier otra pantalla que se conecte (proyector, etc.)
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "kitty"
local fileManager = "thunar"   -- gestor de archivos (SUPER+E)
local menu        = "rofi -show drun"   -- menú de programas


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function () 
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

-- Programas que se abren solos al entrar:
--   waybar = barra superior, mako = notificaciones,
--   hypridle = bloquea/apaga la pantalla si no tocas nada,
--   hyprpolkitagent = ventana que pide la contraseña cuando hace falta.
--   blueman-applet = icono de bluetooth en la bandeja de waybar.
hl.on("hyprland.start", function ()
    hl.exec_cmd("qs -d")            -- barra + panel (Quickshell; antes waybar)
    hl.exec_cmd("mako")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("blueman-applet")   -- icono de bluetooth en la barra
    hl.exec_cmd("fondos --restaurar")  -- fondo de pantalla (awww)
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_THEME", "phinger-cursors-light")  -- cursor Phinger (en ~/.local/share/icons; también phinger-cursors-dark)
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QML_IMPORT_PATH", os.getenv("HOME") .. "/.local/lib/qt6/qml")  -- módulos de Quickshell


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 3,
        gaps_out = 8,

        border_size = 1,

        col = {
            active_border   = "rgba(ffffff55)",  -- gris claro (estilo cristal)
            inactive_border = "rgba(ffffff12)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 16,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 5,   -- cristal líquido: se adivina el fondo (antes 8)
            passes    = 2,
            vibrancy  = 0.6,   -- cristal líquido: coge más color del fondo (antes 0.1696)
            vibrancy_darkness = 0.2,
            contrast  = 1.0,
            brightness = 1.0,
            noise     = 0.012,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- Una sola ventana en el escritorio = como pantalla completa: sin huecos, bordes ni esquinas.
-- (La barra de Quickshell se esconde y solo baja con el ratón 2 s arriba: Barra.qml.)
-- Con 2 o más ventanas todo sigue igual que antes.
hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
hl.window_rule({
    name  = "no-gaps-wtv1",
    match = { float = false, workspace = "w[tv1]" },
    border_size = 0,
    rounding    = 0,
})
hl.window_rule({
    name  = "no-gaps-f1",
    match = { float = false, workspace = "f[1]" },
    border_size = 0,
    rounding    = 0,
})

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        allow_session_lock_restore = true,  -- si el bloqueo se cae, otro puede retomarlo
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "es",   -- teclado español
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = true,   -- como en Windows: el contenido sigue a los dedos
            tap_to_click   = true,  -- tocar el touchpad = clic
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
-- hl.device({
--     name        = "epic-mouse-v1",
--     sensitivity = -0.5,
-- })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/configuring/core/binds/ for more
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal)) -- SUPER+Enter abre kitty
local closeWindowBind = hl.bind("ALT + F4", hl.dsp.window.close()) -- ALT+F4 cierra
hl.bind("SUPER + code:133", hl.dsp.exec_cmd([[sh -c 'echo "$(date +%T) super" >> "$XDG_RUNTIME_DIR/tecla-super.log"; qs ipc call inferior toggle']]), { release = true })  -- SUPER solo = panel inferior en la pestaña Apps (antes rofi / MenuApps.qml). Por código de tecla: por nombre SUPER_L dejó de funcionar
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("qs ipc call inferior toggle"))   -- panel inferior / Apps (alternativa a SUPER solo)
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("qs ipc call panel toggle"))      -- panel de arriba a la derecha (antes SUPER solo)
hl.bind(mainMod .. " + TAB", hl.dsp.exec_cmd("qs ipc call ventanas toggle"))   -- vista de ventanas (Quickshell, Ventanas.qml); antes: rofi -show window
-- Alt+Tab (AltTab.qml). Cada aviso lleva un número creciente para que Quickshell
-- sepa el orden real aunque los "qs ipc" lleguen desordenados (toque rápido: Tab y soltar Alt casi a la vez).
local altContador = 0
local function altAviso(orden)
    altContador = (altContador + 1) % 1000
    hl.exec_cmd("qs ipc call alttab " .. orden .. " " .. string.format("%d", os.time() * 1000 + altContador))
end
hl.bind("ALT + TAB",         function() altAviso("siguiente") end)
hl.bind("ALT + SHIFT + TAB", function() altAviso("anterior") end)                                        -- hacia atrás
hl.bind("ALT + code:64",     function() altAviso("soltar") end, { release = true, non_consuming = true, transparent = true })  -- soltar Alt = ir (sin transparent no se dispara tras Alt+Tab)
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("qs ipc call dashboard toggle"))  -- dashboard
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("qs ipc call inferior toggle"))  -- panel inferior con pestañas
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("qs ipc call ajustes abrir"))     -- ajustes
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("fondos"))                     -- selector de fondos
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("fondos --azar"))      -- fondo al azar
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))    -- dwindle only
-- Ventanas con el teclado (Hyprland 0.57 ignora el botón minimizar de las apps):
--   SUPER+H        → minimizar (va a special:minimizadas; su icono sale en la barra de arriba)
--   SUPER+SHIFT+H  → recuperar la última minimizada
--   SUPER+O        → ver el escritorio (esconde todas las del escritorio actual; otra vez = vuelven)
hl.bind(mainMod .. " + H", hl.dsp.window.move({ workspace = "special:minimizadas", follow = false }))
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.exec_cmd("recuperar-minimizada"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("ver-escritorio"))

-- Atajos extra:
--   SUPER + L          → bloquear la pantalla
--   Impr Pant          → captura de una zona (se copia y se guarda en ~/Imágenes/Capturas)
--   SHIFT + Impr Pant  → captura de toda la pantalla
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind("Print",           hl.dsp.exec_cmd([[sh -c 'f=~/Imágenes/Capturas/$(date +%F_%H-%M-%S).png; grim -g "$(slurp)" "$f" && wl-copy < "$f"']]))
hl.bind("SHIFT + Print",   hl.dsp.exec_cmd([[sh -c 'f=~/Imágenes/Capturas/$(date +%F_%H-%M-%S).png; grim "$f" && wl-copy < "$f"']]))

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("light -A 5 && qs ipc call aviso brillo"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("light -U 5 && qs ipc call aviso brillo"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})


-- App de Ajustes (Quickshell): flotante y centrada
hl.window_rule({
    name  = "ajustes-flotante",
    match = { title = "^Ajustes$", class = "^(org\\.)?quickshell$" },
    float = true,
    size  = "920 620",
    center = true,
})

-- Cristal detrás de la barra, el panel y el menú de Quickshell
hl.layer_rule({ name = "qs-cristal", match = { namespace = "^qs-.*$" }, blur = true, ignore_alpha = 0.05 })  -- 0.05: el cristal casi transparente también se desenfoca
hl.layer_rule({ name = "qs-panel-sin-anim", match = { namespace = "^qs-(panel|inferior)$" }, no_anim = true })  -- la animación ya la hace Quickshell; con la de Hyprland encima iba lenta
hl.layer_rule({ name = "rofi-cristal", match = { namespace = "^rofi$" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ name = "mako-cristal", match = { namespace = "^notifications$" }, blur = true, ignore_alpha = 0.2 })

-- Steam (XWayland) se veía pixelado con escala 1.25:
-- no estirar las apps XWayland y que Steam escale por sí mismo.
hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})
hl.env("STEAM_FORCE_DESKTOPUI_SCALING", "1.25")
