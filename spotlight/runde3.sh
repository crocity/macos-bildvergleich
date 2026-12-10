#!/bin/bash
# Runde 3 (10.12.2026): Schweben/Klick auf die vier Bereichs-Knoepfe, gefuellte Bereiche, Erinnerungs-Aktion, Film.
# Knopf-Mitten aus Lauf 48622365879 (04-bereich-1-auswahl.dunkel.png): x 1060/1124/1188/1252, y 280.
set -u
MODE=$1; OUT=${OUT:-$HOME/aus}; mkdir -p "$OUT"
log(){ echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/ablauf3.$MODE.log"; }
se(){ osascript -e "tell application \"System Events\" to $1" 2>>"$OUT/ablauf3.$MODE.log"; }
k(){ se "keystroke \"$1\"${2:+ using $2}"; }
kc(){ se "key code $1${2:+ using $2}"; }
shot(){ screencapture -x "$OUT/$1.$MODE.png"; log "Bild $1"; }
auf(){ k " " "command down"; sleep 2; }
zu(){ kc 53; sleep 0.6; kc 53; sleep 1; }
weg(){ cliclick m:1900,700; sleep 0.8; }
osascript -e 'quit app "System Settings"' 2>/dev/null
if [ "$MODE" = hell ]; then dark=false; else dark=true; fi
se "tell appearance preferences to set dark mode to $dark"; sleep 3; weg
auf; shot 10-pruef
# Einfuehrung: Klick auf Continue (wirkte in Lauf 48622365879)
cliclick m:960,645 w:300 dd:960,645 w:120 du:960,645; sleep 2; zu
auf; shot 11-leer
kc 125; sleep 1.2; shot 12-leer-pfeil-runter
kc 124; sleep 1.2; shot 12-leer-pfeil-rechts
zu; auf
i=0
for x in 1060 1124 1188 1252; do
  i=$((i+1)); cliclick m:$x,280; sleep 1.5; shot 13-schweben-knopf$i
done
weg; zu
for b in 1:programme 2:dateien 3:aktionen 4:zwischenablage; do
  n=${b%%:*}; x=$((996 + 64*n))
  auf; kc 125; sleep 1; cliclick m:$x,280 w:200 c:$x,280; sleep 5; weg; shot "14-knopf$n-${b##*:}"
  [ $n = 1 ] && { kc 125; sleep 1; shot 14-knopf1-pfeil; }
  zu
  auf; k "$n" "command down"; sleep 8; shot "15-cmd$n-nach8s"; zu
done
auf; k "3" "command down"; sleep 3; k "rem"; sleep 3; shot 16-aktionen-rem
zu; auf; k "Create Reminder"; sleep 3; shot 16-create-reminder; kc 125; sleep 1; shot 16-create-reminder-runter
kc 48; sleep 2; shot 16-create-reminder-tab; zu
osascript -e 'quit app "System Settings"' 2>/dev/null; killall Reminders 2>/dev/null; sleep 1
python3 -c 'import time;print(time.time())' > "$OUT/17-film-start.$MODE.zeit"
screencapture -v -V 6 -x "$OUT/17-film-auf-zu.$MODE.mov" &
P=$!; sleep 1.5
python3 -c 'import time;print(time.time())' > "$OUT/17-film-auf.$MODE.zeit"; k " " "command down"; sleep 2
python3 -c 'import time;print(time.time())' > "$OUT/17-film-zu.$MODE.zeit"; kc 53
wait $P; log "Film fertig"
