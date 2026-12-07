# dotfiles

Личные конфиги, управляемые через [GNU Stow](https://www.gnu.org/software/stow/). Поддерживаются **Arch Linux** и **Ubuntu**.

## Что внутри

Конфиги для: Hyprland 0.57+ (Lua + Hyprspace), менеджер тем `hyprtheme` (GTK4-апплет + 10 тем), Waybar, Wofi, Foot, Ghostty, SwayNC, SwayOSD, Neovim (LazyVim), Zsh (+ Starship, Zoxide, FZF) и др.

## Темы оформления (`hyprtheme`)

Переключение всей среды на лету (Hyprland, анимации, скругления, блюр, Waybar, Foot, Wofi, SwayNC, SwayOSD, Hyprlock, обои, курсор и LazyVim) без выхода из сессии:

- **Иконка `󰏘` в верхней панели Waybar** или **`Alt + Shift + T`** — открыть графический апплет выбора и создания тем (`hyprtheme-gui`).
- **`hyprtheme list` / `hyprtheme set <id>` / `hyprtheme menu`** — переключение через CLI или Wofi.
- **Расширение списка тем**: нажмите **`+ Тема`** в апплете, выполните `hyprtheme new <id> --base <base-id>` или добавьте JSON-файл в `~/.config/hyprtheme/themes/` (подробнее в `hyprtheme/.config/hyprtheme/README.md`).

## Установка

```bash
./init.sh
```

Определяет ОС, устанавливает пакеты, назначает Zsh оболочкой по умолчанию и линкует конфиги в `$HOME`.

Только установить/обновить Hyprland 0.57+ и десктоп-окружение на Ubuntu (`amd64` / `arm64`):

```bash
bash _scripts/ubuntu/install_hyprland.sh
```

Только перелинковать конфиги (без установки пакетов):

```bash
bash _scripts/stow.sh
```

## Структура

Каждая директория верхнего уровня — stow-пакет, содержимое которого зеркалирует путь относительно `$HOME`. Скрипты установки лежат в `_scripts/`.
