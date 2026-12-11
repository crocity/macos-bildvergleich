#!/usr/bin/env python3
# Auf dem Leih-Mac: Fensterrahmen aller sichtbaren Fenster (System Events, Punkte) + NSScreen.frame/visibleFrame als JSON.
import json, subprocess, sys
AS = r'''
set out to ""
tell application "System Events"
  repeat with p in (every process whose background only is false)
    set pn to name of p
    try
      repeat with w in (every window of p)
        try
          set {x, y} to position of w
          set {b, h} to size of w
          set z to "?"
          try
            set z to value of attribute "AXZoomed" of w as string
          end try
          set fs to "?"
          try
            set fs to value of attribute "AXFullScreen" of w as string
          end try
          set out to out & pn & tab & (name of w as string) & tab & x & tab & y & tab & b & tab & h & tab & z & tab & fs & linefeed
        end try
      end repeat
    end try
  end repeat
end tell
return out
'''
JXA = r'''ObjC.import("AppKit");var s=$.NSScreen.mainScreen;var f=s.frame,v=s.visibleFrame;
JSON.stringify({frame:[f.origin.x,f.origin.y,f.size.width,f.size.height],visible:[v.origin.x,v.origin.y,v.size.width,v.size.height],scale:s.backingScaleFactor})'''
def lauf(a, lang="AppleScript"):
    r = subprocess.run(["osascript", "-l", lang, "-e", a], capture_output=True, text=True, timeout=60)
    return r.stdout.strip(), r.stderr.strip()
fenster = []
o, e = lauf(AS)
for z in o.splitlines():
    t = z.split("\t")
    if len(t) >= 8:
        fenster.append({"app": t[0], "titel": t[1], "x": int(float(t[2])), "y": int(float(t[3])), "b": int(float(t[4])), "h": int(float(t[5])), "zoomed": t[6], "vollbild": t[7]})
s, e2 = lauf(JXA, "JavaScript")
try: schirm = json.loads(s)
except Exception: schirm = {"roh": s, "fehler": e2}
print(json.dumps({"marke": sys.argv[1] if len(sys.argv) > 1 else "", "schirm": schirm, "fenster": fenster, "fehler": e}, ensure_ascii=False))
