#!/bin/bash
# Called from /home/lwh/.config/mainline/autostart/mainline-notify.desktop at logon.
# This file is over-written and executed again whenever settings are saved in mainline-gtk
[[ $1 == --autostart ]] && rm -f "/home/lwh/.config/mainline/notification_id" "/home/lwh/.config/mainline/notification_seen.major" "/home/lwh/.config/mainline/notification_seen.minor"
TMP=${XDG_RUNTIME_DIR:-/tmp}
N=${0//\//_}
F="${TMP}/${N}.${$}.p"
trap '[[ -f ${F}_ ]] && read c < ${F}_ && kill $c ;rm -f ${F}{,_}' 0
typeset -i p
shopt -s extglob

# clear previous state (kill previous instance)
echo -n "${DISPLAY} ${$}" > $F
for f in ${TMP}/${N}.+([0-9]).p ;do
	[[ -s $f ]] || continue
	[[ $f -ot $F ]] || continue
	read d p x < $f
	[[ $d == ${DISPLAY} ]] || continue
	((p>1)) || continue
	rm -f $f
	kill $p
done
unset N f p d x

# run whatever the new state should be
VERBOSE=0
while [[ -f $F ]] ;do
	mainline --notify 2>&- >&- || exit
	sleep 2h &
	c=$!
	echo $c >>${F}_
	wait $c
done
