-- #######################################################################################
-- HYPRLAND LUA CONFIG (конвертировано из hyprland.conf, Hyprland 0.55+)
-- Wiki: https://wiki.hypr.land/Configuring/Start/
-- #######################################################################################

-- Файлы подключаются через require("имя") (путь относительно hyprland.lua).
-- mocha.lua должен лежать рядом с этим файлом.
local mocha = require("mocha")

local function file_exists(path)
	if not io or not io.open then
		return false
	end
	local f = io.open(path, "r")
	if f then
		f:close()
		return true
	end
	return false
end

-- Определяем ноутбук по наличию встроенной подсветки или батареи
local is_laptop = file_exists("/sys/class/backlight/dp_aux_backlight")
	or file_exists("/sys/class/power_supply/qcom-battmgr-bat")
	or file_exists("/sys/class/power_supply/BAT0")

-- Загрузка активной темы из hyprtheme (~/.local/state/hyprtheme/current/hypr.lua) с безопасным fallback на mocha
local home_dir = (os and os.getenv and os.getenv("HOME")) or ""
local theme = nil
local theme_lua_path = home_dir .. "/.local/state/hyprtheme/current/hypr.lua"
if file_exists(theme_lua_path) then
	local ok, loaded = pcall(dofile, theme_lua_path)
	if ok and type(loaded) == "table" then
		theme = loaded
	end
end

-- Загрузка плагина Hyprspace (Mission Control обзор всех воркспейсов)
local hyprspace_so = home_dir .. "/.local/share/hypr/plugins/Hyprspace.so"
if file_exists(hyprspace_so) and hl.plugin and hl.plugin.load then
	pcall(hl.plugin.load, hyprspace_so)
end

------------------
---- MONITORS ----
------------------

-- https://wiki.hypr.land/Configuring/Basics/Monitors/
if is_laptop then
	-- Встроенный OLED-экран ноутбука (Lenovo Yoga Slim 7x, 2944x1840)
	hl.monitor({
		output = "eDP-1",
		mode = "preferred",
		position = "0x0",
		scale = 2,
	})

	-- Внешние мониторы по USB-C / DP
	hl.monitor({
		output = "",
		mode = "preferred",
		position = "auto",
		scale = "auto",
	})
else
	-- DP на материнской плате
	hl.monitor({
		output = "DP-1",
		mode = "3840x2160@60",
		position = "0x0",
		scale = 1.5,
	})

	-- HDMI для ТВ: 10 бит и включённый HDR
	hl.monitor({
		output = "HDMI-A-5",
		mode = "3840x2160@60",
		position = "auto",
		scale = 3,
		bitdepth = 10,
		cm = "hdr",
		sdrbrightness = 1.2,
		sdrsaturation = 1.0,
	})

	-- DP (монитор) с 10 бит (HDR на самом мониторе)
	hl.monitor({
		output = "DP-5",
		mode = "3840x2160@60",
		position = "0x0",
		scale = 1.5,
		bitdepth = 10,
	})
end

hl.config({
	render = {
		cm_auto_hdr = 1, -- 1 — автопереключение ТВ в HDR при полноэкранном видео
		send_content_type = false, -- не отправлять HDMI Content Type на ТВ, чтобы в полноэкранном режиме не сбивался уровень чёрного
		-- cm_fs_passthrough = 1, -- проброс метаданных цвета (для версий Hyprland до 0.55; в 0.55+ работает автоматически)
	},
	cursor = {
		no_hardware_cursors = 1, -- отключаем аппаратный KMS-курсор: на AMD Polaris (10-bit) курсор пропадает, а на Snapdragon X Elite (Adreno/msm) renderHWCursorBuffer вызывает SIGABRT в CHyprOpenGLImpl::beginSimple
	},
})

---------------------
---- MY PROGRAMS ----
---------------------

local terminal = "foot"
local fileManager = "dolphin"
local menu =
	'sh -c \'export PATH="$HOME/.local/bin:$PATH"; if command -v fuzzel >/dev/null 2>&1; then pkill -x fuzzel || exec fuzzel; else pkill -x wofi || exec wofi --show drun; fi\''

-------------------
---- AUTOSTART ----
-------------------

-- https://wiki.hypr.land/Configuring/Basics/Autostart/
-- (аналог exec-once; выполняется один раз при старте)
hl.on("hyprland.start", function()
	local cur_name = (theme and theme.cursor_theme) or "catppuccin-mocha-dark-cursors"
	local cur_size = tostring((theme and theme.cursor_size) or 24)
	hl.exec_cmd("hyprctl setcursor " .. cur_name .. " " .. cur_size)
	hl.exec_cmd(
		'for p in /usr/lib/polkit-kde-authentication-agent-1 /usr/lib/*/libexec/polkit-kde-authentication-agent-1 /usr/libexec/polkit-kde-authentication-agent-1; do [ -x "$p" ] && exec "$p"; done'
	)

	hl.exec_cmd("waybar")
	-- Плавные обои через awww-daemon (с автоматическим fallback на hyprpaper)
	hl.exec_cmd("if command -v awww-daemon >/dev/null 2>&1; then exec awww-daemon; else exec hyprpaper; fi")
	hl.exec_cmd("sleep 0.6 && ~/.local/bin/hyprtheme restore")
	hl.exec_cmd("swaync")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("~/.config/hypr/nightlight.sh sync")
	hl.exec_cmd("command -v cliphist >/dev/null && wl-paste --type text --watch cliphist store")
	hl.exec_cmd("command -v cliphist >/dev/null && wl-paste --type image --watch cliphist store")
	hl.exec_cmd("command -v dropbox >/dev/null && dropbox")
	hl.exec_cmd(
		'if ! command -v dropbox >/dev/null 2>&1; then for _ in 1 2 3 4 5 6; do mountpoint -q "$HOME/Dropbox" 2>/dev/null && break; sleep 0.5; done; fi; exec keepassxc'
	)
	hl.exec_cmd("command -v corectrl >/dev/null && corectrl")

	if is_laptop then
		hl.exec_cmd("command -v blueman-applet >/dev/null && blueman-applet")
		hl.exec_cmd("command -v kanshi >/dev/null && kanshi")
	end

	-- Swayosd
	hl.exec_cmd("swayosd-server")
	hl.exec_cmd("~/.config/hypr/layout-osd.sh")

	-- Автосборка Hyprspace (например, после обновления Hyprland на Arch)
	if not (hl.plugin and hl.plugin.overview) then
		hl.exec_cmd("~/.config/hypr/build-hyprspace.sh --auto")
	end

	hl.exec_cmd(
		"dbus-update-activation-environment --systemd PATH WAYLAND_DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORMTHEME HYPRLAND_INSTANCE_SIGNATURE"
	)
end)

hl.on("monitor.added", function()
	hl.exec_cmd("~/.config/hypr/nightlight.sh sync")
end)

hl.on("monitor.removed", function()
	hl.exec_cmd("~/.config/hypr/nightlight.sh sync")
end)

-----------------------------
---- ENVIRONMENT VARIABLES ----
-----------------------------

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/
if home_dir ~= "" then
	local cur_path = (os and os.getenv and os.getenv("PATH")) or "/usr/local/bin:/usr/bin:/bin"
	local extra_bins = {
		home_dir .. "/.local/bin",
		home_dir .. "/go/bin",
		home_dir .. "/.cargo/bin",
		home_dir .. "/.npm-global/bin",
	}
	for i = #extra_bins, 1, -1 do
		local dir = extra_bins[i]
		if not (":" .. cur_path .. ":"):find(":" .. dir .. ":", 1, true) then
			cur_path = dir .. ":" .. cur_path
		end
	end
	hl.env("PATH", cur_path)
end
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "kde")

-------------------
---- PERMISSIONS ----
-------------------

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Изменения требуют перезапуска Hyprland

-- hl.config({
--     ecosystem = {
--         enforce_permissions = true,
--     },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")

-----------------------
---- LOOK AND FEEL ----
-----------------------

-- https://wiki.hypr.land/Configuring/Basics/Variables/
local tg = (theme and theme.general) or {}
local td = (theme and theme.decoration) or {}
local tb = td.blur or {}
local ts = td.shadow or {}

hl.config({
	general = {
		gaps_in = (is_laptop and tg.gaps_in_laptop) or tg.gaps_in or 5,
		gaps_out = (is_laptop and tg.gaps_out_laptop) or tg.gaps_out or 20,

		border_size = tg.border_size or 2,

		col = {
			active_border = tg.active_border or {
				colors = { "rgba(" .. mocha.mauveAlpha .. "ee)", "rgba(" .. mocha.blueAlpha .. "ee)" },
				angle = 45,
			},
			inactive_border = tg.inactive_border or ("rgba(" .. mocha.overlay0Alpha .. "aa)"),
		},

		resize_on_border = tg.resize_on_border or false,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = (td.rounding ~= nil and td.rounding) or 10,
		rounding_power = td.rounding_power or 2,

		active_opacity = td.active_opacity or 1.0,
		inactive_opacity = td.inactive_opacity or 1.0,
		dim_inactive = td.dim_inactive or false,
		dim_strength = td.dim_strength or 0.05,

		shadow = {
			enabled = ts.enabled ~= false,
			range = ts.range or 4,
			render_power = ts.render_power or 3,
			color = ts.color or ("rgba(" .. mocha.crustAlpha .. "ee)"),
			color_inactive = ts.color_inactive or ts.color or ("rgba(" .. mocha.crustAlpha .. "aa)"),
		},

		blur = {
			enabled = tb.enabled ~= false,
			size = tb.size or 3,
			passes = (is_laptop and tb.passes_laptop) or tb.passes or 1,
			vibrancy = tb.vibrancy or 0.1696,
			noise = tb.noise or 0.0,
			contrast = tb.contrast or 1.0,
			brightness = tb.brightness or 1.0,
		},
	},

	animations = {
		enabled = true,
	},
})

-- Анимации (берутся из активного профиля hyprtheme или fallback по умолчанию)
if theme and theme.curves and theme.animations then
	hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
	for _, c in ipairs(theme.curves) do
		hl.curve(c.name, { type = "bezier", points = c.points })
	end
	local a = theme.animations
	hl.animation({ leaf = "global", enabled = true, speed = a.global.speed, bezier = a.global.bezier })
	hl.animation({ leaf = "border", enabled = true, speed = a.border.speed, bezier = a.border.bezier })
	if a.borderangle and a.borderangle.enabled then
		hl.animation({
			leaf = "borderangle",
			enabled = true,
			speed = math.min(100, is_laptop and a.borderangle.speed_laptop or a.borderangle.speed_desktop),
			bezier = is_laptop and a.border.bezier or "linear",
			style = is_laptop and "once" or "loop",
		})
	else
		hl.animation({ leaf = "borderangle", enabled = false })
	end
	hl.animation({ leaf = "windows", enabled = true, speed = a.windows.speed, bezier = a.windows.bezier, style = a.windows.style })
	hl.animation({ leaf = "windowsIn", enabled = true, speed = a.windowsIn.speed, bezier = a.windowsIn.bezier, style = a.windowsIn.style })
	hl.animation({ leaf = "windowsOut", enabled = true, speed = a.windowsOut.speed, bezier = a.windowsOut.bezier, style = a.windowsOut.style })
	hl.animation({ leaf = "fade", enabled = true, speed = a.fade.speed, bezier = a.fade.bezier })
	hl.animation({ leaf = "fadeIn", enabled = true, speed = a.fade.speed, bezier = a.fade.bezier })
	hl.animation({ leaf = "fadeOut", enabled = true, speed = a.fade.speed, bezier = a.fade.bezier })
	hl.animation({ leaf = "layers", enabled = true, speed = a.layersIn.speed, bezier = a.layersIn.bezier })
	hl.animation({ leaf = "layersIn", enabled = true, speed = a.layersIn.speed, bezier = a.layersIn.bezier, style = a.layersIn.style })
	hl.animation({ leaf = "layersOut", enabled = true, speed = a.layersOut.speed, bezier = a.layersOut.bezier, style = a.layersOut.style })
	hl.animation({ leaf = "workspaces", enabled = true, speed = a.workspaces.speed, bezier = a.workspaces.bezier, style = a.workspaces.style })
	hl.animation({ leaf = "workspacesIn", enabled = true, speed = a.workspaces.speed, bezier = a.workspaces.bezier, style = a.workspaces.style })
	hl.animation({ leaf = "workspacesOut", enabled = true, speed = a.workspaces.speed, bezier = a.workspaces.bezier, style = a.workspaces.style })
else
	hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
	hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
	hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
	hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })
	hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

	hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
	hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
	hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
	hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, bezier = "easeOutQuint", style = "popin 87%" })
	hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
	hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
	hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
	hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
	hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
	hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
	hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
	hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
	hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
	hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
	hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
	hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
end

-- "Smart gaps" / "No gaps when only" — раскомментируй всё, если нужно
-- https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name   = "no-gaps-wtv1",
--     match  = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name   = "no-gaps-f1",
--     match  = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

hl.config({
	dwindle = {
		preserve_split = true, -- You probably want this
	},

	misc = {
		force_default_wallpaper = -1, -- 0 или 1 отключает аниме-обои
		disable_hyprland_logo = false, -- true отключает логотип / аниме-фон
	},
})

---------------
---- INPUT ----
---------------

hl.config({
	input = {
		kb_layout = "us,ru",
		kb_variant = "",
		kb_model = "",
		kb_options = "grp:ctrl_space_toggle",
		kb_rules = "",

		follow_mouse = 1,

		sensitivity = 0, -- -1.0 - 1.0, 0 — без изменений

		touchpad = {
			natural_scroll = true,
		},
	},
})

-- Жесты переключения воркспейсов 3 и 4 пальцами на тачпаде
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

-- Настройка Hyprspace (Mission Control — цвета из активной темы)
if hl.plugin and hl.plugin.overview then
	local ov = (theme and theme.overview) or {}
	hl.config({
		plugin = {
			overview = {
				panelColor = ov.panelColor or ("rgba(" .. mocha.mantleAlpha .. "dd)"),
				panelBorderColor = ov.panelBorderColor or ("rgba(" .. mocha.mauveAlpha .. "ee)"),
				workspaceActiveBackground = ov.workspaceActiveBackground or ("rgba(" .. mocha.surface0Alpha .. "cc)"),
				workspaceInactiveBackground = ov.workspaceInactiveBackground or ("rgba(" .. mocha.crustAlpha .. "aa)"),
				workspaceActiveBorder = ov.workspaceActiveBorder or ("rgba(" .. mocha.mauveAlpha .. "ee)"),
				workspaceInactiveBorder = ov.workspaceInactiveBorder or ("rgba(" .. mocha.overlay0Alpha .. "88)"),
				panelHeight = 220,
				panelBorderWidth = ov.panelBorderWidth or 2,
				workspaceMargin = 12,
				workspaceBorderSize = 2,
				centerAligned = true,
				autoDrag = true,
				autoScroll = true,
				exitOnClick = true,
				switchOnDrop = true,
				exitOnSwitch = true,
				showEmptyWorkspace = false,
				showNewWorkspace = false,
				disableGestures = true, -- используем нативные жесты Hyprland для 3 и 4 пальцев
			},
		},
	})
end

-- Свайп 3 и 4 пальцами вверх/вниз — открыть/закрыть обзор всех воркспейсов (как в macOS Mission Control)
local function overview_open()
	if hl.plugin and hl.plugin.overview then
		hl.plugin.overview.open()
	end
end
local function overview_close()
	if hl.plugin and hl.plugin.overview then
		hl.plugin.overview.close()
	end
end

hl.gesture({ fingers = 3, direction = "up", action = overview_open })
hl.gesture({ fingers = 4, direction = "up", action = overview_open })
hl.gesture({ fingers = 3, direction = "down", action = overview_close })
hl.gesture({ fingers = 4, direction = "down", action = overview_close })

---------------------
---- KEYBINDINGS ----
---------------------

-- https://wiki.hypr.land/Configuring/Basics/Binds/
-- local mainMod = "SUPER" -- клавиша "Windows"
local mainMod = "ALT" -- ALT как основной модификатор

-- Шпаргалка по всем горячим клавишам (wofi)
hl.bind(
	mainMod .. " + slash",
	hl.dsp.exec_cmd("~/.config/hypr/keybinds.py"),
	{ desc = "Показать список горячих клавиш" }
)

-- Обзор всех воркспейсов (Mission Control / Hyprspace)
hl.bind(
	mainMod .. " + TAB",
	function()
		if hl.plugin and hl.plugin.overview then
			hl.plugin.overview.toggle()
		end
	end,
	{ desc = "Обзор всех воркспейсов (Mission Control)" }
)

-- Основные приложения и действия
hl.bind(
	mainMod .. " + return",
	hl.dsp.exec_cmd("~/.config/hypr/hyprcwd.bash " .. terminal .. ' "$(hyprcwd)"'),
	{ desc = "Открыть терминал (" .. terminal .. ")" }
)
hl.bind(
	mainMod .. " + E",
	hl.dsp.exec_cmd(fileManager),
	{ desc = "Файловый менеджер (" .. fileManager .. ")" }
)
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu), { desc = "Меню приложений (fuzzel)" })
hl.bind(
	mainMod .. " + N",
	hl.dsp.exec_cmd("swaync-client -t -sw"),
	{ desc = "Центр уведомлений (swaync)" }
)
hl.bind(
	mainMod .. " + A",
	hl.dsp.exec_cmd("~/.config/waybar/scripts/audio_changer.py"),
	{ desc = "Выбрать аудиоустройство" }
)
hl.bind(
	mainMod .. " + T",
	hl.dsp.exec_cmd("darkman toggle"),
	{ desc = "Переключить светлую/тёмную тему" }
)
hl.bind(
	mainMod .. " + SHIFT + T",
	hl.dsp.exec_cmd("~/.local/bin/hyprtheme gui"),
	{ desc = "Апплет выбора темы оформления (Hyprtheme)" }
)
hl.bind(
	mainMod .. " + SHIFT + W",
	hl.dsp.exec_cmd("~/.local/bin/hyprtheme wallpapers"),
	{ desc = "Апплет выбора обоев 4K (Hyprtheme)" }
)
hl.bind(
	mainMod .. " + Escape",
	hl.dsp.exec_cmd("~/.config/hypr/power-menu.sh"),
	{ desc = "Меню питания (сон, перезагрузка, выход)" }
)

-- Повседневные утилиты (буфер обмена, эмодзи, OCR, пипетка, запись экрана, ночной свет)
hl.bind(
	"SUPER + V",
	hl.dsp.exec_cmd("~/.config/hypr/clipboard.sh"),
	{ desc = "История буфера обмена (cliphist)" }
)
hl.bind(
	"SUPER + period",
	hl.dsp.exec_cmd("~/.config/hypr/emoji.sh"),
	{ desc = "Выбор эмодзи и символов (rofimoji)" }
)
hl.bind(
	"SUPER + SHIFT + O",
	hl.dsp.exec_cmd("~/.config/hypr/ocr.sh"),
	{ desc = "OCR: распознать текст с экрана в буфер" }
)
hl.bind(
	"SUPER + SHIFT + C",
	hl.dsp.exec_cmd("~/.config/hypr/colorpicker.sh"),
	{ desc = "Пипетка цвета #HEX (hyprpicker)" }
)
hl.bind(
	"SUPER + R",
	hl.dsp.exec_cmd("~/.config/hypr/screenrecord.sh"),
	{ desc = "Запись области экрана (старт / стоп)" }
)
hl.bind(
	"SUPER + SHIFT + R",
	hl.dsp.exec_cmd("~/.config/hypr/screenrecord.sh --full"),
	{ desc = "Запись всего экрана (старт / стоп)" }
)
hl.bind(
	"SUPER + SHIFT + N",
	hl.dsp.exec_cmd("~/.config/hypr/nightlight.sh toggle"),
	{ desc = "Ночной свет вкл/выкл (hyprsunset)" }
)

-- Управление окнами
-- ЗАРЕЗЕРВИРОВАНО для автозаполнения KeePassXC (НЕ биндить!): ALT + O, ALT + U
hl.bind(mainMod .. " + C", hl.dsp.window.close(), { desc = "Закрыть активное окно" })
hl.bind(
	mainMod .. " + F",
	hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
	{ desc = "Полный экран" }
)
hl.bind(
	mainMod .. " + SHIFT + F",
	hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),
	{ desc = "Развернуть окно (с баром)" }
)
hl.bind(
	mainMod .. " + V",
	hl.dsp.window.float({ action = "toggle" }),
	{ desc = "Плавающий режим окна" }
)
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(), { desc = "Псевдо-тайлинг (dwindle)" })
hl.bind(
	mainMod .. " + SHIFT + P",
	hl.dsp.window.pin(),
	{ desc = "Закрепить плавающее окно на всех воркспейсах" }
)
hl.bind(
	mainMod .. " + backslash",
	hl.dsp.layout("togglesplit"),
	{ desc = "Переключить направление сплита (dwindle)" }
)
hl.bind(
	mainMod .. " + SHIFT + O",
	hl.dsp.window.move({ monitor = "+1" }),
	{ desc = "Перенести окно на другой монитор" }
)

-- Фокус на соседнее окно: mainMod + H/J/K/L
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }), { desc = "Фокус: влево" })
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }), { desc = "Фокус: вниз" })
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }), { desc = "Фокус: вверх" })
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), { desc = "Фокус: вправо" })

-- Поменять окно местами: mainMod + SHIFT + H/J/K/L
hl.bind(
	mainMod .. " + SHIFT + H",
	hl.dsp.window.swap({ direction = "left" }),
	{ desc = "Поменять окно: влево" }
)
hl.bind(
	mainMod .. " + SHIFT + J",
	hl.dsp.window.swap({ direction = "down" }),
	{ desc = "Поменять окно: вниз" }
)
hl.bind(
	mainMod .. " + SHIFT + K",
	hl.dsp.window.swap({ direction = "up" }),
	{ desc = "Поменять окно: вверх" }
)
hl.bind(
	mainMod .. " + SHIFT + L",
	hl.dsp.window.swap({ direction = "right" }),
	{ desc = "Поменять окно: вправо" }
)

-- Изменение размера окна с клавиатуры: mainMod + CTRL + H/J/K/L
hl.bind(
	mainMod .. " + CTRL + H",
	hl.dsp.window.resize({ x = -40, y = 0, relative = true }),
	{ repeating = true, desc = "Размер окна: уже" }
)
hl.bind(
	mainMod .. " + CTRL + L",
	hl.dsp.window.resize({ x = 40, y = 0, relative = true }),
	{ repeating = true, desc = "Размер окна: шире" }
)
hl.bind(
	mainMod .. " + CTRL + K",
	hl.dsp.window.resize({ x = 0, y = -40, relative = true }),
	{ repeating = true, desc = "Размер окна: ниже" }
)
hl.bind(
	mainMod .. " + CTRL + J",
	hl.dsp.window.resize({ x = 0, y = 40, relative = true }),
	{ repeating = true, desc = "Размер окна: выше" }
)

-- Переключение воркспейсов: mainMod + [0-9]
-- Перенос активного окна на воркспейс: mainMod + SHIFT + [0-9]
for i = 1, 10 do
	local key = i % 10 -- 10 -> клавиша 0
	hl.bind(
		mainMod .. " + " .. key,
		hl.dsp.focus({ workspace = i }),
		{ desc = "Воркспейс: перейти на " .. i }
	)
	hl.bind(
		mainMod .. " + SHIFT + " .. key,
		hl.dsp.window.move({ workspace = i }),
		{ desc = "Воркспейс: перенести окно на " .. i }
	)
end

-- Спец. воркспейсы (scratchpads: общий, выпадающий терминал, музыка)
hl.bind(
	mainMod .. " + S",
	hl.dsp.workspace.toggle_special("magic"),
	{ desc = "Показать/скрыть scratchpad" }
)
hl.bind(
	mainMod .. " + SHIFT + S",
	hl.dsp.window.move({ workspace = "special:magic" }),
	{ desc = "Отправить окно в scratchpad" }
)
hl.bind(
	mainMod .. " + grave",
	hl.dsp.workspace.toggle_special("term"),
	{ desc = "Выпадающий терминал (scratchpad)" }
)
hl.bind(
	mainMod .. " + SHIFT + grave",
	hl.dsp.window.move({ workspace = "special:term" }),
	{ desc = "Отправить окно в scratchpad терминала" }
)
hl.bind(
	mainMod .. " + M",
	hl.dsp.workspace.toggle_special("music"),
	{ desc = "Выпадающий плеер / музыка (scratchpad)" }
)
hl.bind(
	mainMod .. " + SHIFT + M",
	hl.dsp.window.move({ workspace = "special:music" }),
	{ desc = "Отправить окно в scratchpad музыки" }
)

-- Плавный зум экрана (лупа): SUPER + колесо мыши / СКМ для сброса
local zoom_level = 1.0
hl.bind("SUPER + mouse_down", function()
	zoom_level = math.min(4.0, zoom_level + 0.35)
	hl.config({ cursor = { zoom_factor = zoom_level } })
end, { desc = "Увеличить масштаб экрана (лупа)" })
hl.bind("SUPER + mouse_up", function()
	zoom_level = math.max(1.0, zoom_level - 0.35)
	hl.config({ cursor = { zoom_factor = zoom_level } })
end, { desc = "Уменьшить масштаб экрана (лупа)" })
hl.bind("SUPER + mouse:274", function()
	zoom_level = 1.0
	hl.config({ cursor = { zoom_factor = 1.0 } })
end, { desc = "Сбросить зум экрана (100%)" })

-- Прокрутка воркспейсов колесом мыши
hl.bind(
	mainMod .. " + mouse_down",
	hl.dsp.focus({ workspace = "e+1" }),
	{ desc = "Следующий воркспейс" }
)
hl.bind(
	mainMod .. " + mouse_up",
	hl.dsp.focus({ workspace = "e-1" }),
	{ desc = "Предыдущий воркспейс" }
)

-- Перемещение / изменение размера окон: mainMod + ЛКМ / ПКМ
hl.bind(
	mainMod .. " + mouse:272",
	hl.dsp.window.drag(),
	{ mouse = true, desc = "Перетащить окно мышкой" }
)
hl.bind(
	mainMod .. " + mouse:273",
	hl.dsp.window.resize(),
	{ mouse = true, desc = "Изменить размер окна мышкой" }
)

-- Мультимедиа: громкость и яркость монитора Dell U3223QE (DDC/CI)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("~/.config/hypr/volume.sh +5"),
	{ locked = true, repeating = true, desc = "Громкость +5%" }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("~/.config/hypr/volume.sh -5"),
	{ locked = true, repeating = true, desc = "Громкость -5%" }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("~/.config/hypr/volume.sh mute"),
	{ locked = true, repeating = true, desc = "Выключить/включить звук" }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("~/.config/hypr/volume.sh mic-mute"),
	{ locked = true, repeating = true, desc = "Выключить/включить микрофон" }
)

-- Яркость Dell U3223QE (клавиши яркости + SUPER + / - для обычных клавиатур)
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("~/.config/hypr/brightness.sh +10"),
	{ locked = true, desc = "Яркость Dell U3223QE +10%" }
)
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("~/.config/hypr/brightness.sh -10"),
	{ locked = true, desc = "Яркость Dell U3223QE -10%" }
)
hl.bind(
	"SUPER + equal",
	hl.dsp.exec_cmd("~/.config/hypr/brightness.sh +10"),
	{ locked = true, desc = "Яркость Dell U3223QE +10%" }
)
hl.bind(
	"SUPER + minus",
	hl.dsp.exec_cmd("~/.config/hypr/brightness.sh -10"),
	{ locked = true, desc = "Яркость Dell U3223QE -10%" }
)
hl.bind(
	"SUPER + 0",
	hl.dsp.exec_cmd("~/.local/bin/auto-brightness --force"),
	{ locked = true, desc = "Автояркость Dell U3223QE (по солнцу и погоде)" }
)

-- Требуется playerctl (bindl -> locked)
hl.bind(
	"XF86AudioNext",
	hl.dsp.exec_cmd("swayosd-client --playerctl next"),
	{ locked = true, desc = "Следующий трек" }
)
hl.bind(
	"XF86AudioPause",
	hl.dsp.exec_cmd("swayosd-client --playerctl play-pause"),
	{ locked = true, desc = "Пауза / воспроизведение" }
)
hl.bind(
	"XF86AudioPlay",
	hl.dsp.exec_cmd("swayosd-client --playerctl play-pause"),
	{ locked = true, desc = "Пауза / воспроизведение" }
)
hl.bind(
	"XF86AudioPrev",
	hl.dsp.exec_cmd("swayosd-client --playerctl prev"),
	{ locked = true, desc = "Предыдущий трек" }
)

-- Скриншоты
hl.bind("Print", hl.dsp.exec_cmd("hyprshot -m window"), { desc = "Скриншот окна" })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("hyprshot -m region"), { desc = "Скриншот области" })
hl.bind("CTRL + Print", hl.dsp.exec_cmd("hyprshot -m output"), { desc = "Скриншот всего экрана" })
hl.bind(
	mainMod .. " + Print",
	hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"),
	{ desc = "Скриншот области в буфер" }
)
hl.bind(
	"SUPER + SHIFT + S",
	hl.dsp.exec_cmd("~/.config/hypr/screenshot-annotate.sh"),
	{ desc = "Скриншот области с редактором (satty)" }
)

-- Сессия
hl.bind("SUPER + SHIFT + L", hl.dsp.exec_cmd("hyprlock"), { desc = "Заблокировать экран" })
hl.bind("SUPER + SHIFT + M", hl.dsp.exit(), { desc = "Выйти из Hyprland" })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Игнорировать запросы maximize от приложений
hl.window_rule({
	name = "suppress-maximize-events",
	match = { class = ".*" },
	suppress_event = "maximize",
})

-- Фикс проблем с перетаскиванием в XWayland
hl.window_rule({
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},
	no_focus = true,
})

-- Плавающие утилиты и диалоги
hl.window_rule({
	name = "float-pavucontrol",
	match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol)$" },
	float = true,
})

hl.window_rule({
	name = "float-corectrl",
	match = { class = "^org\\.corectrl\\.CoreCtrl$" },
	float = true,
})

hl.window_rule({
	name = "float-pip",
	match = { title = "^(Picture-in-Picture|Картинка в картинке)$" },
	float = true,
	pin = true,
})

hl.window_rule({
	name = "float-hyprtheme",
	match = { class = "^com\\.vxxvvxxv\\.hyprtheme$" },
	float = true,
	center = true,
	size = { 960, 690 },
})

hl.window_rule({
	name = "float-waybar-updates",
	match = { class = "^waybar-updates$" },
	float = true,
	center = true,
	size = { 960, 640 },
})

-- Авто-float системных диалогов, утилит сети/Bluetooth и редактора скриншотов Satty
hl.window_rule({
	name = "float-system-dialogs",
	match = {
		class = "^(xdg-desktop-portal-gtk|nm-connection-editor|blueman-manager|org\\.kde\\.kcalc|com\\.gabm\\.satty)$",
	},
	float = true,
	center = true,
})

hl.window_rule({
	name = "float-file-pickers",
	match = {
		title = "^(Open File|Save File|Choose Files|Select File|Открытие файла|Сохранение файла)$",
	},
	float = true,
	center = true,
})

-- Приватность при шаринге экрана (KeePassXC скрыт чёрным экраном в Meet/Zoom/OBS)
hl.window_rule({
	name = "privacy-keepassxc",
	match = { class = "^org\\.keepassxc\\.KeePassXC$" },
	no_screen_share = true,
})

-- Не гасить экран (hypridle) во время полноэкранного видео / игр
hl.window_rule({
	name = "idle-inhibit-fullscreen",
	match = { fullscreen = true },
	idle_inhibit = "fullscreen",
})

-- OLED Smart No-Border: скрывать рамку, когда на воркспейсе открыто всего одно тайловое окно
if theme and theme.smart_single_border then
	hl.window_rule({
		name = "oled-smart-single-border",
		match = { float = false, workspace = "w[tv1]" },
		border_size = 0,
	})
end

-- Размытие стеклянных оверлейных слоёв (Waybar, Fuzzel, Wofi, SwayNC, SwayOSD)
if not theme or theme.layer_blur then
	for _, ns in ipairs({ "waybar", "launcher", "wofi", "swaync-control-center", "swaync-notification-window", "swayosd" }) do
		hl.layer_rule({
			name = "blur-" .. ns,
			match = { namespace = "^" .. ns .. "$" },
			blur = true,
			ignore_alpha = 0.28,
		})
	end
end

if theme and theme.instant_wofi then
	for _, ns in ipairs({ "launcher", "wofi" }) do
		hl.layer_rule({
			name = "instant-" .. ns,
			match = { namespace = "^" .. ns .. "$" },
			no_anim = true,
		})
	end
end
