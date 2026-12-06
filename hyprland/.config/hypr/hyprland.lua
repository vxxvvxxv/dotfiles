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

-- Загрузка плагина Hyprspace (Mission Control обзор всех воркспейсов)
local home_dir = (os and os.getenv and os.getenv("HOME")) or ""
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
		-- cm_fs_passthrough = 1, -- проброс метаданных цвета (для версий Hyprland до 0.55; в 0.55+ работает автоматически)
	},
})

---------------------
---- MY PROGRAMS ----
---------------------

local terminal = "foot"
local fileManager = "dolphin"
local menu = "wofi --show drun"

-------------------
---- AUTOSTART ----
-------------------

-- https://wiki.hypr.land/Configuring/Basics/Autostart/
-- (аналог exec-once; выполняется один раз при старте)
hl.on("hyprland.start", function()
	hl.exec_cmd("hyprctl setcursor catppuccin-mocha-dark-cursors 24")
	hl.exec_cmd(
		'for p in /usr/lib/polkit-kde-authentication-agent-1 /usr/lib/*/libexec/polkit-kde-authentication-agent-1 /usr/libexec/polkit-kde-authentication-agent-1; do [ -x "$p" ] && exec "$p"; done'
	)

	hl.exec_cmd("waybar")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("swaync")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("command -v dropbox >/dev/null && dropbox")
	hl.exec_cmd("keepassxc")
	hl.exec_cmd("command -v corectrl >/dev/null && corectrl")

	if is_laptop then
		hl.exec_cmd("command -v nm-applet >/dev/null && nm-applet --indicator")
		hl.exec_cmd("command -v blueman-applet >/dev/null && blueman-applet")
	end

	-- Swayosd
	hl.exec_cmd("swayosd-server")
	hl.exec_cmd("~/.config/hypr/layout-osd.sh")

	-- Автосборка Hyprspace (например, после обновления Hyprland на Arch)
	if not (hl.plugin and hl.plugin.overview) then
		hl.exec_cmd("~/.config/hypr/build-hyprspace.sh --auto")
	end

	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORMTHEME")
end)

-----------------------------
---- ENVIRONMENT VARIABLES ----
-----------------------------

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/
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
hl.config({
	general = {
		gaps_in = 5,
		gaps_out = 20,

		border_size = 2,

		col = {
			active_border = {
				colors = { "rgba(" .. mocha.mauveAlpha .. "ee)", "rgba(" .. mocha.blueAlpha .. "ee)" },
				angle = 45,
			},
			inactive_border = "rgba(" .. mocha.overlay0Alpha .. "aa)",
		},

		-- Изменение размера окон перетаскиванием границ и промежутков
		resize_on_border = false,

		-- Перед включением см. https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/
		allow_tearing = false,

		layout = "dwindle",
	},

	decoration = {
		rounding = 10,
		rounding_power = 2,

		-- Прозрачность активных и неактивных окон
		active_opacity = 1.0,
		inactive_opacity = 1.0,

		shadow = {
			enabled = true,
			range = 4,
			render_power = 3,
			color = "rgba(" .. mocha.crustAlpha .. "ee)",
		},

		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},
	},

	animations = {
		enabled = true,
	},
})

-- Анимации по умолчанию: https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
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

-- Настройка Hyprspace (Mission Control в стиле Catppuccin Mocha)
if hl.plugin and hl.plugin.overview then
	hl.config({
		plugin = {
			overview = {
				panelColor = "rgba(" .. mocha.mantleAlpha .. "dd)",
				panelBorderColor = "rgba(" .. mocha.mauveAlpha .. "ee)",
				workspaceActiveBackground = "rgba(" .. mocha.surface0Alpha .. "cc)",
				workspaceInactiveBackground = "rgba(" .. mocha.crustAlpha .. "aa)",
				workspaceActiveBorder = "rgba(" .. mocha.mauveAlpha .. "ee)",
				workspaceInactiveBorder = "rgba(" .. mocha.overlay0Alpha .. "88)",
				panelHeight = 220,
				panelBorderWidth = 2,
				workspaceMargin = 12,
				workspaceBorderSize = 2,
				centerAligned = true,
				autoDrag = true,
				autoScroll = true,
				exitOnClick = true,
				switchOnDrop = true,
				exitOnSwitch = true,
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
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu), { desc = "Меню приложений (wofi)" })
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

-- Управление окнами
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
	mainMod .. " + O",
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

-- Спец. воркспейс (scratchpad)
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
	hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"),
	{ locked = true, repeating = true, desc = "Выключить/включить звук" }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"),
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

-- Размытие фона для SwayOSD
hl.layer_rule({
	name = "blur-swayosd",
	match = { namespace = "^swayosd$" },
	blur = true,
	ignore_alpha = 0.5,
})
