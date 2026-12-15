#!/bin/sh

export SESSION_TYPE=x11 XDG_SESSION_TYPE=x11 GDK_BACKEND=x11
export XDG_CURRENT_DESKTOP=dwm XDG_SESSION_DESKTOP=dwm

if [ "${1:-}" != --dwm-session ]; then
    exec dbus-run-session -- sh "$0" --dwm-session
fi

for hook in /etc/X11/xinit/xinitrc.d/?*.sh; do
    if [ -x "$hook" ]; then
        . "$hook"
    fi
done

if [ -f "$HOME/.Xresources" ]; then
    xrdb -merge "$HOME/.Xresources"
fi
if command -v xbindkeys >/dev/null; then
    xbindkeys
fi
if [ -r "$HOME/.local/bin/scripts/autostart.sh" ]; then
    (cd "$HOME" && sh "$HOME/.local/bin/scripts/autostart.sh")
fi
exec dwm
