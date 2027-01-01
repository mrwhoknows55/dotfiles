#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
xdg_config="${XDG_CONFIG_HOME:-$HOME/.config}"
config="$xdg_config/hypr"
state="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-workstation"
packages=(
    hyprland hyprpaper hyprlock hypridle hyprsunset waybar rofi dunst
    alacritty ttf-jetbrains-mono rofimoji jq libnotify adwaita-icon-theme
    grim slurp wl-clipboard cliphist brightnessctl
    pipewire pipewire-audio wireplumber libpulse pavucontrol playerctl blueman
    xorg-xwayland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk qt6-wayland xdg-user-dirs udiskie
)
mode=preview
install_packages=false
restore_id=''

usage() {
    printf '%s\n' "Usage: $0 [--apply [--packages] | --restore BACKUP-ID | --help]"
}

while (( $# )); do
    case "$1" in
        --apply) [[ $mode == preview ]] || { usage >&2; exit 2; }; mode=apply ;;
        --packages) install_packages=true ;;
        --restore)
            [[ $mode == preview && $# -ge 2 && $2 =~ ^[[:alnum:]_-]+$ ]] || { usage >&2; exit 2; }
            mode=restore
            restore_id=$2
            shift ;;
        --help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done
if $install_packages && [[ $mode != apply ]]; then
    usage >&2
    exit 2
fi

. /etc/os-release
[[ $ID == arch ]] || { printf 'This installer targets Arch Linux.\n' >&2; exit 1; }
(( EUID != 0 )) || { printf 'Run as the desktop user.\n' >&2; exit 1; }
umask 077

files=(hyprland.lua home/.Xresources home/.xinitrc home/.local/bin/start-desktop
    xdg/alacritty/alacritty.toml xdg/rofi/config.rasi xdg/dunst/dunstrc xdg/sxhkd/sxhkdrc
    xdg/gtk-3.0/gtk.css xdg/gtk-4.0/gtk.css)
for source in "$repo"/.config/hypr/workstation/*; do
    files+=("workstation/${source##*/}")
done

destination_for() {
    case "$1" in
        home/*) printf '%s/%s\n' "$HOME" "${1#home/}" ;;
        xdg/*) printf '%s/%s\n' "$xdg_config" "${1#xdg/}" ;;
        *) printf '%s/%s\n' "$config" "$1" ;;
    esac
}

if [[ $mode != preview ]]; then
    mkdir -p -- "$state"
    exec 9>"$state/install.lock"
    flock -x 9
fi

same_file() {
    [[ -f $2 && ! -L $2 ]] || return 1
    [[ ( -x $1 && -x $2 ) || ( ! -x $1 && ! -x $2 ) ]] && cmp -s -- "$1" "$2"
}

# Stage replacements on the destination filesystem so readers see a complete file.
replace_file() {
    local source=$1 destination=$2 temporary
    temporary=$(mktemp -- "${destination%/*}/.hypr-install.XXXXXXXX")
    if cp -aT -- "$source" "$temporary" && mv -fT -- "$temporary" "$destination"; then
        return
    fi
    rm -f -- "$temporary"
    return 1
}

restore_files() {
    local backup=$1 path previous destination
    while IFS= read -r path; do
        destination=$(destination_for "$path")
        previous="$backup/original/$path"
        if [[ -e $previous || -L $previous ]]; then
            replace_file "$previous" "$destination" || return
        else
            rm -f -- "$destination" || return
        fi
    done < "$backup/manifest"
}

if [[ -L $config || -L $config/workstation ]]; then
    printf 'Use real directories for %s and its workstation subdirectory.\n' "$config" >&2
    exit 1
fi

if [[ $mode == restore ]]; then
    backup="$state/$restore_id"
    [[ -f $backup/complete ]] || { printf 'Unknown deployment: %s\n' "$restore_id" >&2; exit 1; }
    [[ $(cat "$backup/config-path") == "$config" ]] || { printf 'This backup belongs to a different config path.\n' >&2; exit 1; }
    if [[ -f $backup/home-path && $(cat "$backup/home-path") != "$HOME" ]]; then
        printf 'This backup belongs to a different home directory.\n' >&2
        exit 1
    fi
    while IFS= read -r path; do
        destination=$(destination_for "$path")
        [[ ! -L ${destination%/*} ]] || { printf 'Use a real directory for %s.\n' "${destination%/*}" >&2; exit 1; }
        same_file "$backup/deployed/$path" "$destination" || {
            printf 'Restore stopped because %s changed since deployment.\n' "$destination" >&2
            exit 1
        }
    done < "$backup/manifest"
    restore_files "$backup"
    mv -- "$backup/complete" "$backup/restored"
    printf 'Restored %s\n' "$restore_id"
    exit 0
fi

declare -A sources=()
changes=()
for path in "${files[@]}"; do
    case "$path" in
        home/*) source="$repo/${path#home/}" ;;
        xdg/*) source="$repo/.config/${path#xdg/}" ;;
        *) source="$repo/.config/hypr/$path" ;;
    esac
    sources[$path]=$source
    destination=$(destination_for "$path")
    [[ ! -L ${destination%/*} ]] || { printf 'Use a real directory for %s.\n' "${destination%/*}" >&2; exit 1; }
    if same_file "$source" "$destination"; then
        continue
    fi
    if [[ -L $destination || -f $destination ]]; then
        printf 'Back up and replace %s\n' "$destination"
    elif [[ -e $destination ]]; then
        printf 'Unsupported destination: %s\n' "$destination" >&2
        exit 1
    else
        printf 'Install %s\n' "$destination"
    fi
    changes+=("$path")
done

printf 'Optional commands (install separately if needed):\n'
for command in zeditor brave firefox thunar spotify dropbox galculator chromium adb scrcpy; do
    command -v "$command" >/dev/null || printf '  Missing %s\n' "$command"
done
printf 'Brave (brave-bin), Spotify, and Dropbox may require the AUR.\n'

if [[ $mode == preview ]]; then
    printf 'Official packages available through --apply --packages:\n  %s\n' "${packages[*]}"
    exit 0
fi
if $install_packages; then
    sudo pacman -Syu --needed "${packages[@]}"
fi
if (( ${#changes[@]} == 0 )); then
    printf 'Configs are up to date.\n'
    exit 0
fi

backup=$(mktemp -d "$state/$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX")
printf '%s\n' "$config" > "$backup/config-path"
printf '%s\n' "$HOME" > "$backup/home-path"
printf '%s\n' "${changes[@]}" > "$backup/manifest"
for path in "${changes[@]}"; do
    destination=$(destination_for "$path")
    mkdir -p -- "$(dirname -- "$backup/original/$path")" "$(dirname -- "$backup/deployed/$path")"
    if [[ -e $destination || -L $destination ]]; then
        cp -aT -- "$destination" "$backup/original/$path"
    fi
    cp -aT -- "${sources[$path]}" "$backup/deployed/$path"
done

rollback() {
    local result=$?
    if (( result != 0 )); then
        restore_files "$backup" || printf 'Rollback failed. Backup is at %s\n' "$backup" >&2
    fi
}
trap rollback EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
for path in "${changes[@]}"; do
    destination=$(destination_for "$path")
    mkdir -p -- "${destination%/*}"
    replace_file "$backup/deployed/$path" "$destination"
done
touch -- "$backup/complete"
trap - EXIT INT TERM
printf 'Deployment ID: %s\nStart Hyprland from a free TTY with ~/.local/bin/start-desktop hyprland.\n' "${backup##*/}"
