#!/bin/bash
# Runde 4 (10.12.2026, Daniel: "Deutsch ist zwingend"): Spotlight-Oberflaeche deutsch machen und die Zustaende deutsch fotografieren.
# Schritt 1 findet den Prozess, der das Spotlight-Fenster wirklich zeigt (Prozessliste vor/nach dem Oeffnen), Schritt 2 startet ihn neu.
set -u
OUT=${OUT:-$HOME/aus}; mkdir -p "$OUT"
log(){ echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/ablauf4.log"; }
se(){ osascript -e "tell application \"System Events\" to $1" 2>>"$OUT/ablauf4.log"; }
k(){ se "keystroke \"$1\"${2:+ using $2}"; }
kc(){ se "key code $1${2:+ using $2}"; }
auf(){ k " " "command down"; sleep 2; }
zu(){ kc 53; sleep 0.6; kc 53; sleep 1; }
weg(){ cliclick m:1900,700; sleep 0.8; }
procs(){ ps -axo pid=,comm= | sort -k2; }
# --- Sprache ueberall setzen ---
for d in -g com.apple.Spotlight com.apple.spotlight.ui com.apple.Spotlight.ui; do defaults write $d AppleLanguages -array de-DE de 2>/dev/null; done
defaults write -g AppleLocale de_DE
sudo defaults write /Library/Preferences/.GlobalPreferences AppleLanguages -array de-DE de
killall -u "$USER" cfprefsd 2>/dev/null; sleep 2
# --- Einfuehrung weg (Klick wie Lauf 48622365879) ---
auf; screencapture -x "$OUT/40-pruef.png"
cliclick m:960,645 w:300 dd:960,645 w:120 du:960,645; sleep 2; zu
# --- Welcher Prozess zeigt Spotlight? ---
procs > "$OUT/procs-zu.txt"; auf; procs > "$OUT/procs-auf.txt"
lsappinfo visibleProcessList > "$OUT/lsappinfo-auf.txt" 2>&1
lsappinfo front >> "$OUT/lsappinfo-auf.txt" 2>&1
osascript -e 'tell application "System Events" to get name of every process whose visible is true' >> "$OUT/lsappinfo-auf.txt" 2>&1
osascript -e 'tell application "System Events" to get {name, unix id} of every process whose frontmost is true' >> "$OUT/lsappinfo-auf.txt" 2>&1
python3 - "$OUT" <<'PY' >> "$OUT/fenster-besitzer.txt" 2>&1
import sys, Quartz
for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, Quartz.kCGNullWindowID):
    b=w.get('kCGWindowBounds',{})
    print(w.get('kCGWindowOwnerName'), w.get('kCGWindowOwnerPID'), w.get('kCGWindowLayer'), w.get('kCGWindowName'), int(b.get('X',0)),int(b.get('Y',0)),int(b.get('Width',0)),int(b.get('Height',0)))
PY
zu
diff <(awk '{print $2}' "$OUT/procs-zu.txt" | sort -u) <(awk '{print $2}' "$OUT/procs-auf.txt" | sort -u) > "$OUT/procs-diff.txt"
log "neu beim Oeffnen: $(grep '^>' "$OUT/procs-diff.txt" | tr '\n' ' ')"
# Besitzer des Fensters in der Mitte oben (Spotlight-Tafel bei y~252..308, Breite 640)
BES=$(awk '$5>=600 && $5<=700 && $7>=600 && $7<=700 {print $2}' "$OUT/fenster-besitzer.txt" | head -1)
log "Fenster-Besitzer-PID: ${BES:-?} ($(ps -o comm= -p ${BES:-1} 2>/dev/null))"
# --- Neu starten: Fensterbesitzer, alle neuen Prozesse, bekannte Kandidaten ---
for p in $BES $(grep '^>' "$OUT/procs-diff.txt" | awk '{print $2}' | xargs -n1 basename 2>/dev/null); do
  [ -n "$p" ] || continue
  if [[ "$p" =~ ^[0-9]+$ ]]; then kill "$p" 2>/dev/null && log "kill PID $p"; else killall "$p" 2>/dev/null && log "killall $p"; fi
done
killall Spotlight SpotlightUIService SearchUI 2>/dev/null
sleep 4
# --- Deutsch? Zustaende fotografieren (dunkel, dann hell) ---
for MODE in dunkel hell; do
  if [ $MODE = hell ]; then dark=false; else dark=true; fi
  se "tell appearance preferences to set dark mode to $dark"; sleep 3; weg
  shot(){ screencapture -x "$OUT/$1.$MODE.png"; log "Bild $1.$MODE"; }
  auf; shot 41-leer
  cliclick m:960,645 w:300 dd:960,645 w:120 du:960,645; sleep 1.5   # falls Einfuehrung wieder da (neuer Prozess)
  zu; auf; shot 41-leer-2
  kc 125; sleep 1; kc 124; sleep 1.2; shot 42-knoepfe-tastatur; zu
  auf; for i in 1 2 3 4; do x=$((996 + 64*i)); cliclick m:$x,280; sleep 1.3; shot "43-schweben-knopf$i"; done; weg; zu
  for b in 1:programme 2:dateien 3:aktionen 4:zwischenablage; do
    n=${b%%:*}; x=$((996 + 64*n)); auf; kc 125; sleep 1; cliclick m:$x,280 w:200 c:$x,280; sleep 5; weg; shot "44-knopf$n-${b##*:}"; zu
  done
  auf; k "Safari"; sleep 3; shot 45-tippen-app; kc 125; sleep 1; kc 125; sleep 1; shot 46-auswahl
  k "y" "command down"; sleep 2.5; shot 46-quicklook; kc 53; sleep 1; zu
  auf; k "Rechnung"; sleep 3; shot 45-tippen-datei; zu
  auf; k "Wetter Karlsruhe"; sleep 4; shot 45-tippen-web; zu
  auf; k "128*7+15"; sleep 3; shot 47-rechnen; zu
  auf; k "100 Euro in Dollar"; sleep 4; shot 47-waehrung; zu
  auf; k "Leuchtturm"; sleep 4; shot 47-woerterbuch; zu
  auf; k "Erinnerung"; sleep 3; shot 48-aktion-suche; kc 48; sleep 2; shot 48-aktion-tab; zu
  auf; k "Gruppe erstellen"; sleep 3; shot 48-gruppe-suche; kc 48; sleep 2; shot 48-gruppe-tab; zu
  osascript -e 'quit app "System Settings"' 2>/dev/null; killall Reminders Erinnerungen 2>/dev/null
done
defaults read com.apple.Spotlight > "$OUT/defaults-spotlight.txt" 2>&1
log fertig
