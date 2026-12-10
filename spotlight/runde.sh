#!/bin/bash
# Spotlight-Zustaende fotografieren (Daniel 10.12.2026: "mehr Bilder, wie Spotlight unter macOS 27 aussieht").
# Aufruf: runde.sh <hell|dunkel>   -- schreibt nach $OUT (Standard ~/aus). Nur fotografieren, keine Geheimnisse.
set -u
MODE=$1; OUT=${OUT:-$HOME/aus}; AX=$HOME/ax; mkdir -p "$OUT"
log(){ echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/ablauf.$MODE.log"; }
se(){ osascript -e "tell application \"System Events\" to $1" 2>>"$OUT/ablauf.$MODE.log"; }
k(){ se "keystroke \"$1\"${2:+ using $2}"; }
kc(){ se "key code $1${2:+ using $2}"; }
shot(){ screencapture -x "$OUT/$1.$MODE.png"; log "Bild $1"; }
sp(){ pgrep -x Spotlight | head -1; }
dump(){ $AX dump "$(sp)" > "$OUT/$1.$MODE.ax.txt" 2>&1; log "AX $1: $(wc -l < "$OUT/$1.$MODE.ax.txt") Zeilen"; }
auf(){ k " " "command down"; sleep 2; }
zu(){ kc 53; sleep 0.6; kc 53; sleep 1; }
leeren(){ k "a" "command down"; kc 51; sleep 1.2; }
tippe(){ leeren; k "$1"; sleep "${2:-3}"; }
schwebe(){ cliclick "m:$1,$2"; sleep 1.5; }

aufraeumen(){ osascript -e 'quit app "System Settings"' 2>/dev/null; killall "System Settings" Reminders Erinnerungen 2>/dev/null; osascript -e 'tell application "Finder" to activate' 2>/dev/null; sleep 1.5; }
aufraeumen
if [ "$MODE" = hell ]; then dark=false; else dark=true; fi
se "tell appearance preferences to set dark mode to $dark"; sleep 3
cliclick m:1900,540
log "Modus $MODE, AX vertraut: $($AX trusted)"

# --- 0. Einfuehrung (nur, wenn sie noch kommt) ---
auf; dump 00-pruef
log "Spotlight-PID $(sp); ps: $(ps -axo pid,comm | grep -i spotlight | tr '\n' ' ')"
if grep -qiE 'continue|fortfahren|weiter"' "$OUT/00-pruef.$MODE.ax.txt" || [ ! -s "$OUT/00-pruef.$MODE.ax.txt" ] || grep -q "kein Prozess" "$OUT/00-pruef.$MODE.ax.txt"; then
  shot 00-einfuehrung
  defaults read com.apple.Spotlight > "$OUT/defaults-vorher.$MODE.txt" 2>&1
  $AX press "$(sp)" Continue Fortfahren Weiter >> "$OUT/ablauf.$MODE.log" 2>&1 && log "Continue per AXPress" || {
    log "AXPress ging nicht, Klick auf gefundene Position"
    read x y w h < <($AX find "$(sp)" Continue Fortfahren Weiter) || true
    if [ -n "${w:-}" ]; then cx=$((x + w/2)); cy=$((y + h/2)); else cx=960; cy=645; fi   # 960,645 = Mitte des blauen Knopfs in Lauf 48610715112
    cliclick "m:$cx,$cy" w:300 "dd:$cx,$cy" w:120 "du:$cx,$cy"; log "Klick $cx,$cy"
  }
  sleep 2; shot 00-nach-continue; zu; auf; dump 00-pruef2
  defaults read com.apple.Spotlight > "$OUT/defaults-nachher.$MODE.txt" 2>&1
  grep -qiE 'continue|fortfahren' "$OUT/00-pruef2.$MODE.ax.txt" && log "WARNUNG: Einfuehrung noch da" || log "Einfuehrung weg"
fi

# --- 1. leer ---
shot 01-leer; dump 01-leer
# --- 2. Schweben ueber den Bereichs-Knoepfen ---
i=0
for n in "Programme|Apps|Applications|Anwendungen" "Dateien|Files|Dokumente" "Aktionen|Actions|Kurzbefehle|Shortcuts" "Zwischenablage|Clipboard"; do
  i=$((i+1)); IFS='|' read -ra cand <<< "$n"
  if read x y w h < <($AX find "$(sp)" "${cand[@]}" 2>/dev/null); then
    schwebe $((x + w/2)) $((y + h/2)); shot "02-schweben-$i-${cand[0]}"; log "Knopf ${cand[0]} bei $x,$y ${w}x$h"
  else log "Knopf ${cand[0]} nicht gefunden"; fi
done
[ $i -gt 0 ] && dump 02-schweben-letzt
cliclick m:1900,540; sleep 1
# Ruhig auf die Leiste selbst
if read x y w h < <($AX find "$(sp)" "Spotlight-Suche" "Spotlight Search" "Suchen" 2>/dev/null); then schwebe $((x + w - 40)) $((y + h/2)); shot 02-schweben-leiste; cliclick m:1900,540; fi

# --- 3. Tippen ---
tippe "Safari"; shot 03-tippen-app; dump 03-tippen-app
kc 125; sleep 1; shot 06-auswahl-1runter; kc 125; sleep 1; shot 06-auswahl-2runter; dump 06-auswahl
k "y" "command down"; sleep 2.5; shot 06-quicklook-h-cmdY; kc 53; sleep 1; shot 06-nach-quicklook
se 'keystroke space using shift down'; sleep 2.5; shot 06-quicklook-h-shiftspace; kc 53; sleep 1
tippe "Rechnung"; shot 03-tippen-datei; dump 03-tippen-datei
kc 125; sleep 1; shot 06-datei-ausgewaehlt
k "y" "command down"; sleep 2.5; shot 06-quicklook-cmdY; kc 53; sleep 1
tippe "Wetter Karlsruhe" 4; shot 03-tippen-web; dump 03-tippen-web
tippe "Kroatien" 4; shot 03-tippen-begriff; dump 03-tippen-begriff
zu

# --- 4. Bereiche einzeln ---
for b in 1:programme 2:dateien 3:aktionen 4:zwischenablage; do
  auf; k "${b%%:*}" "command down"; sleep 3; shot "04-bereich-${b%%:*}-${b##*:}"; dump "04-bereich-${b%%:*}-${b##*:}"
  [ "${b%%:*}" = 1 ] && { kc 125; sleep 1; kc 124; sleep 1; shot 04-bereich-1-auswahl; }
  zu
done

# --- 5. Rechnen, Umrechnen, Woerterbuch, Schnellaktion ---
auf
tippe "128*7+15"; shot 05-rechnen; dump 05-rechnen
tippe "30 cm in Zoll"; shot 05-umrechnen
tippe "100 Euro in Dollar" 4; shot 05-waehrung
tippe "Leuchtturm" 4; shot 05-woerterbuch; dump 05-woerterbuch
zu; auf; k "3" "command down"; sleep 2
tippe "Erinnerung" 3; shot 05-aktion-suche; dump 05-aktion-suche
kc 48; sleep 2; shot 05-aktion-tab; dump 05-aktion-tab
kc 36; sleep 2.5; shot 05-aktion-enter; dump 05-aktion-enter
zu; zu; aufraeumen

aufraeumen
# --- 7. Film Oeffnen/Schliessen ---
python3 -c 'import time;print(time.time())' > "$OUT/07-film-start.$MODE.zeit"
screencapture -v -V 6 -x "$OUT/07-film-auf-zu.$MODE.mov" &
P=$!; sleep 1.5
python3 -c 'import time;print(time.time())' > "$OUT/07-film-auf.$MODE.zeit"; auf; sleep 1.5
python3 -c 'import time;print(time.time())' > "$OUT/07-film-zu.$MODE.zeit"; kc 53
wait $P; log "Film fertig"
ls -la "$OUT" | tail -5
