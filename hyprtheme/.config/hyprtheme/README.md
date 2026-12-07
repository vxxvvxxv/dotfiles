# Hyprtheme — Система тем оформления Hyprland

Единый декларативный движок тем и графический апплет для **Hyprland 0.57+**, управляющий сразу всем окружением:
- **Hyprland** (цвета рамок, градиенты, скругления `rounding` / фаски `rounding_power`, `blur`, цветные тени `shadow`, кривые Безье и скорости анимаций, цвета `Hyprspace` Mission Control, тема курсора);
- **Waybar** (как цветовая палитра, так и сама архитектура бара: `islands` — 3 острова, `flat-kanji` — плоская полоса с кандзи, `shelf` — тёплая полка, `brutalist` — модульная сетка `0px`, `hud` — тактический радар);
- **Foot 1.26+** (живая перекраска даже уже открытых терминалов через OSC + `SIGUSR1`/`SIGUSR2`);
- **Wofi**, **SwayNC**, **SwayOSD**, **Hyprlock**, **Hyprpaper** (автогенерация 3.2K обоев под палитру или свои обои) и **LazyVim** (автообновление через `fs_event`).

## Управление

- **Иконка `󰏘` в верхней панели Waybar** (или **`Alt + Shift + T`**, или приложение *Hyprtheme* в меню `Alt + Space`) — открывает/закрывает графический апплет выбора тем.
- **ПКМ по иконке `󰏘`** (или `hyprtheme menu`) — быстрый список тем в Wofi.
- **CLI**:
  ```bash
  hyprtheme list                    # список всех установленных тем
  hyprtheme set tokyo-night         # мгновенно применить тему
  hyprtheme border current "#3f3f46" # OLED-графитовая рамка для текущей темы (или default / none)
  hyprtheme oled --smart-border on --bar-safe on # включить OLED-защиту рамок и Waybar
  hyprtheme new my-theme            # создать шаблон новой темы
  hyprtheme new my-cyber --base cyberpunk-hud
  ```

## Как добавить свою тему

Любой `.json`-файл, добавленный в `~/.config/hyprtheme/themes/` (`dotfiles/hyprtheme/.config/hyprtheme/themes/`), **автоматически** появляется в графическом апплете и в CLI без правки кода.

Проще всего создать новую тему командой:
```bash
hyprtheme new my-theme --base liquid-obsidian
nvim ~/.config/hyprtheme/themes/my-theme.json
```

Опциональное поле `"wallpaper": "~/.config/backgrounds/my-image.jpg"` позволяет привязать к теме конкретную картинку обоев (если поле не задано — движок автоматически рендерит бесшовные 3.2K обои под палитру темы в `~/.cache/hyprtheme/wallpapers/`).
