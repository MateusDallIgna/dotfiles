#!/bin/bash

shopt -s nullglob

CWD=$(pwd)

CURRENT_THEME="$(head -n 1 ~/.cache/current_theme.txt)"
WALLPAPER_PATH=$HOME/.local/share/themes/$CURRENT_THEME/wallpapers

cd "$WALLPAPER_PATH" || exit

CACHE_DIR="/tmp/rofi-wp-cache/$CURRENT_THEME"
mkdir -p "$CACHE_DIR"

make_thumb() {
    if command -v magick >/dev/null 2>&1; then
        magick "$1" -resize x500 -gravity center -crop 340x500+0+0 +repage "$2"
    elif command -v convert >/dev/null 2>&1; then
        convert "$1" -resize x500 -gravity center -crop 340x500+0+0 +repage "$2"
    else
        gm convert "$1" -resize x500 -gravity center -crop 340x500+0+0 +repage "$2"
    fi
}

SELECTED_WALLPAPER=$(for theme in *.jpg *.jpeg *.png *.gif; do
    case "$(file -b --mime-type "$theme")" in
        image/*) ;;
        *) continue ;;
    esac
    thumb="$CACHE_DIR/${theme%.*}.png"
    if [ ! -f "$thumb" ] || [ "$theme" -nt "$thumb" ]; then
        make_thumb "$theme" "$thumb" 2>/dev/null
    fi
    echo -en "$theme\0icon\x1f$thumb\n"
done | rofi -i -dmenu -p "" -theme ~/.config/rofi/styles/wallpaperluncher.rasi)

if [ -n "$SELECTED_WALLPAPER" ]; then
    awww img -t center --transition-duration 3 --transition-fps 60 "$WALLPAPER_PATH/$SELECTED_WALLPAPER"
    echo "$SELECTED_WALLPAPER" > "$HOME/.local/share/themes/$CURRENT_THEME/wall.set"
    cp "$WALLPAPER_PATH/$SELECTED_WALLPAPER" "$HOME/.config/rofi/backgrounds/current_wallpaper.png"
fi

cd "$CWD" || exit
