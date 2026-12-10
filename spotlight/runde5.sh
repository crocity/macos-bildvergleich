#!/bin/bash
# Runde 5 (10.12.2026): Animation + Glas. Leih-Mac hat reduceMotion=1/reduceTransparency=1 (Runner-Vorgabe) ->
# ausschalten, Oeffnen/Schliessen filmen, Glasfarben fotografieren; dazu Animationswerte aus den UI-Frameworks (dyld-Cache).
set -u
OUT=${OUT:-$HOME/aus}; mkdir -p "$OUT/sdk"
log(){ echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/ablauf5.log"; }
se(){ osascript -e "tell application \"System Events\" to $1" 2>>"$OUT/ablauf5.log"; }
k(){ se "keystroke \"$1\"${2:+ using $2}"; }
kc(){ se "key code $1${2:+ using $2}"; }
weg(){ cliclick m:1900,700; sleep 0.8; }
zeit(){ python3 -c 'import time;print(time.time())'; }
# --- Bedienungshilfen: Ist-Stand, dann aus ---
for d in com.apple.universalaccess; do defaults read $d reduceMotion; defaults read $d reduceTransparency; done > "$OUT/ua-vorher.txt" 2>&1
defaults write com.apple.universalaccess reduceMotion -bool false 2>>"$OUT/ua-vorher.txt"
defaults write com.apple.universalaccess reduceTransparency -bool false 2>>"$OUT/ua-vorher.txt"
sudo -u "$USER" defaults write com.apple.universalaccess reduceMotion -int 0 2>/dev/null
# Rueckfall ueber die Systemeinstellungen-Skriptschnittstelle
osascript -e 'tell application "System Events" to tell appearance preferences to set reduce motion to false' 2>>"$OUT/ua-vorher.txt" || true
{ defaults read com.apple.universalaccess reduceMotion; defaults read com.apple.universalaccess reduceTransparency; } > "$OUT/ua-nachher.txt" 2>&1
log "UA vorher: $(tr '\n' ' ' < "$OUT/ua-vorher.txt") | nachher: $(tr '\n' ' ' < "$OUT/ua-nachher.txt")"
# --- Deutsch + Siri neu (wie Runde 4) ---
defaults write -g AppleLanguages -array de-DE de; defaults write -g AppleLocale de_DE
killall -u "$USER" cfprefsd 2>/dev/null; sleep 1
killall Dock SystemUIServer ControlCenter "Siri AI" WindowManager 2>/dev/null; sleep 6
# Einfuehrung zweimal wegklicken (einmal je Prozessstart)
for n in 1 2; do k " " "command down"; sleep 2.5; screencapture -x "$OUT/50-pruef$n.png"; cliclick m:960,645 w:300 dd:960,645 w:120 du:960,645; sleep 2; kc 53; sleep 0.6; kc 53; sleep 1; done
# --- Filme + Glasbilder je Erscheinungsbild ---
for MODE in hell dunkel; do
  [ $MODE = hell ] && dark=false || dark=true
  se "tell appearance preferences to set dark mode to $dark"; sleep 3; weg
  for n in 1 2 3; do
    zeit > "$OUT/51-film$n-start.$MODE.zeit"
    screencapture -v -V 4 -x "$OUT/51-film$n.$MODE.mov" & P=$!
    sleep 1.2; zeit > "$OUT/51-film$n-auf.$MODE.zeit"; k " " "command down"
    sleep 1.4; zeit > "$OUT/51-film$n-zu.$MODE.zeit"; kc 53
    wait $P; sleep 1
  done
  k " " "command down"; sleep 2; screencapture -x "$OUT/52-glas-leer.$MODE.png"
  k "Safari"; sleep 3; screencapture -x "$OUT/52-glas-treffer.$MODE.png"; kc 53; sleep 0.6; kc 53; sleep 1
  # Knopf -> Raster (Uebergang, vom Newsroom-Video bekannt) filmen
  k " " "command down"; sleep 2; kc 125; sleep 1
  zeit > "$OUT/53-raster-start.$MODE.zeit"; screencapture -v -V 4 -x "$OUT/53-raster.$MODE.mov" & P=$!
  sleep 1.2; zeit > "$OUT/53-raster-klick.$MODE.zeit"; cliclick m:1060,280 w:150 c:1060,280
  wait $P; kc 53; sleep 0.6; kc 53; sleep 1
done
{ defaults read com.apple.universalaccess reduceMotion; defaults read com.apple.universalaccess reduceTransparency; } > "$OUT/ua-ende.txt" 2>&1
log "Filme fertig"
# --- SDK: UI-Frameworks aus dem dyld-Cache ---
S=$OUT/sdk
P=$(pgrep -x "Siri AI" | head -1); ps -o comm= -p ${P:-1} > "$S/siri-ai-pfad.txt"; ps -o comm= -p $(pgrep -x Siri | head -1) >> "$S/siri-ai-pfad.txt" 2>/dev/null
DSC=$(ls /System/Volumes/Preboot/Cryptexes/OS/System/Library/dyld/dyld_shared_cache_arm64e 2>/dev/null || ls /System/Library/dyld/dyld_shared_cache_arm64e 2>/dev/null)
log "Cache: $DSC"
BILDER="SpotlightUIInternal SpotlightUIShared SpotlightUIServices SearchUI SiriUIFoundation SiriUICore SiriUI"
mkdir -p $S/x
brew install blacktop/tap/ipsw >/dev/null 2>&1 && log "ipsw $(ipsw version 2>&1 | head -1)"
if command -v ipsw >/dev/null; then
  for b in $BILDER; do ipsw dyld extract "$DSC" "$b" --output "$S/x" >> "$S/ipsw.log" 2>&1 || echo "kein $b" >> "$S/ipsw.log"; done
fi
if [ -z "$(find $S/x -type f 2>/dev/null | head -1)" ]; then
  log "ipsw lieferte nichts, Rueckfall dsc_extractor"
  BUN=$(find /Applications/Xcode*.app -name dsc_extractor.bundle 2>/dev/null | head -1)
  clang -fblocks -o $HOME/dsc spotlight/dsc.c && mkdir -p $HOME/dscx && $HOME/dsc "$BUN" "$DSC" $HOME/dscx 2>"$S/dsc.log"
  for b in $BILDER; do f=$(find $HOME/dscx -path "*/$b.framework/*" -type f -name "$b" | head -1); [ -n "$f" ] && cp "$f" "$S/x/$b"; done
fi
for b in Siri SiriAI; do f=$(find /System/Library/CoreServices /System/Library/PrivateFrameworks -maxdepth 4 -path "*$b.app/Contents/MacOS/*" -type f 2>/dev/null | head -1); [ -n "$f" ] && echo "$b -> $f" >> "$S/apps.txt"; done
ls -laR $S/x > "$S/extrahiert.txt" 2>&1
MUSTER='[Aa]nimat|[Ss]pring|[Dd]amping|[Ss]tiffness|[Bb]ounce|[Dd]uration|[Tt]ransition|[Ff]ade|[Rr]eveal|[Pp]resent|[Dd]ismiss|[Aa]ppear|[Mm]orph|[Ee]xpand|[Cc]ollapse|[Ss]cale|[Bb]lur|[Gg]lass|[Rr]educeMotion|[Ss]ettl'
for f in $(find $S/x -type f); do
  n=$(basename $f)
  strings -a "$f" | grep -E "$MUSTER" | sort -u > "$S/$n.strings.txt"
  nm -a "$f" 2>/dev/null | awk '{print $NF}' | swift demangle 2>/dev/null | grep -E "$MUSTER" | sort -u > "$S/$n.symbole.txt"
  log "$n: $(wc -l < $S/$n.strings.txt) Texte, $(wc -l < $S/$n.symbole.txt) Symbole"
done
log fertig
