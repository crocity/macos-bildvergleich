#!/bin/bash
# Runde 6 (10.12.2026): Animations-Spur (SUITraceWindowAnimations) + Zeitlupe (SUIWindowSizeAnimationSpeed) -- Schalter aus SpotlightUIShared.
set -u
OUT=${OUT:-$HOME/aus}; mkdir -p "$OUT"
meld(){ echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/ablauf6.log"; }
se(){ osascript -e "tell application \"System Events\" to $1" 2>>"$OUT/ablauf6.log"; }
k(){ se "keystroke \"$1\"${2:+ using $2}"; }
kc(){ se "key code $1${2:+ using $2}"; }
zeit(){ python3 -c 'import time;print(time.time())'; }
DOMS="com.apple.Spotlight com.apple.campo com.apple.SpotlightUI -g"
setze(){ for d in $DOMS; do defaults write $d "$1" $2 "$3" 2>/dev/null; done; }
neu_siri(){ killall -u "$USER" cfprefsd 2>/dev/null; sleep 1; killall "Siri AI" 2>/dev/null; sleep 5; for n in 1 2; do k " " "command down"; sleep 2.5; cliclick m:960,645 w:300 dd:960,645 w:120 du:960,645; sleep 2; kc 53; sleep 0.6; kc 53; sleep 1; done; }
defaults write com.apple.universalaccess reduceMotion -bool false; defaults write com.apple.universalaccess reduceTransparency -bool false
defaults write -g AppleLanguages -array de-DE de; defaults write -g AppleLocale de_DE
se "tell appearance preferences to set dark mode to true"
for d in $DOMS; do defaults read $d > "$OUT/defaults-vorher-$d.txt" 2>&1; done
osascript -e 'id of app "Siri AI"' > "$OUT/siri-ai-bundle.txt" 2>&1
# --- 1. Spur ---
setze SUITraceWindowAnimations -bool true
neu_siri
/usr/bin/log stream --level debug --style compact --predicate 'process == "Siri AI" OR process == "Siri" OR subsystem CONTAINS[c] "spotlight"' > "$OUT/61-spur-stream.log" 2>&1 & L=$!
sleep 2
for n in 1 2 3; do zeit >> "$OUT/61-zeiten.txt"; k " " "command down"; sleep 1.5; zeit >> "$OUT/61-zeiten.txt"; kc 53; sleep 1.5; done
k " " "command down"; sleep 1.5; k "Safari"; sleep 2.5; kc 53; sleep 0.8; kc 53; sleep 1.2      # Erweitern/Einklappen
k " " "command down"; sleep 1.5; kc 125; sleep 1; cliclick m:1060,280 w:150 c:1060,280; sleep 2.5; kc 53; sleep 0.8; kc 53; sleep 1
kill $L; sleep 1
/usr/bin/log show --last 3m --info --debug --style compact --predicate 'process == "Siri AI" OR process == "Siri"' > "$OUT/61-spur-show.log" 2>&1
grep -iE "anim|trace|duration|spring|expan|collaps|invocation|frame" "$OUT/61-spur-stream.log" "$OUT/61-spur-show.log" | sort -u > "$OUT/61-spur-treffer.txt"
meld "Spur: $(wc -l < "$OUT/61-spur-stream.log") Zeilen stream, $(wc -l < "$OUT/61-spur-show.log") show, $(wc -l < "$OUT/61-spur-treffer.txt") Treffer"
# --- 2. Zeitlupe ---
for sp in 1 0.2; do
  setze SUIWindowSizeAnimationSpeed -float $sp
  neu_siri
  for n in 1 2; do
    zeit > "$OUT/62-lupe$sp-$n-start.zeit"; screencapture -v -V 7 -x "$OUT/62-lupe$sp-$n.mov" & P=$!
    sleep 1.2; zeit > "$OUT/62-lupe$sp-$n-auf.zeit"; k " " "command down"
    sleep 2.5; k "Safari"; sleep 1.5; zeit > "$OUT/62-lupe$sp-$n-zu.zeit"; kc 53; sleep 0.6; kc 53
    wait $P; sleep 1
  done
done
for d in $DOMS; do defaults delete $d SUITraceWindowAnimations 2>/dev/null; defaults delete $d SUIWindowSizeAnimationSpeed 2>/dev/null; done
meld fertig
