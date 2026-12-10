if status is-interactive
    # Commands to run in interactive sessions can go here
end

if status is-login
	if test -z "$WAYLAND_DISPLAY"; and test "$XDG_VTNR" = 1; and test -z "$NIRI_AUTOSTART"
		set -x NIRI_AUTOSTART 1
		exec niri-session
	end
end
