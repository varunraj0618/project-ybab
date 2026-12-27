#!/usr/bin/env python3
"""Turn a copy of the "Little Bean" Claude artifact into the web files bundled in the iPhone app.

Usage: python3 iphone/scripts/import_artifact.py <folder holding the artifact's index.html, learn.js, content.json, illustrations/>

Every edit below must match exactly once. If the artifact changes one of these places, the
script stops and says which, instead of quietly shipping a half-converted page.
"""
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT, NATIVE = ROOT / "Web", ROOT / "NativeWeb"

ALERTS = r"""/* ---------- after feed alert ----------
   One notification on this iPhone, moved to N minutes after the newest feed began. */
const W={fresh:{},t:null},flatMin=()=>typeof S.set.flat==='number'?S.set.flat:40;
function wsoon(){clearTimeout(W.t);W.t=setTimeout(()=>{if(!S.got)return;const m=flatMin(),f=lastFeed(),t=Math.max(f?f.t:0,S.live.feed?S.live.feed.startedAt:0),at=m&&t?t+m*6e4:0;Native.alert(at>Date.now()?at:0,m)},250)}
function wstart(){}
/* ---------- backups ---------- */
$('d_fields').addEventListener('click',async e=>{const b=e.target.closest('[data-native]');if(!b)return;
  try{if(b.dataset.native==='export'){await Native.exportLogs();return}
    const r=JSON.parse(await Native.importLogs());if(r.cancelled)return;$('dlg').close();toast(r.added+' entries added'+(r.kept?', '+r.kept+' already here':''));setTimeout(()=>location.reload(),1600)}
  catch(x){$('d_err').textContent=String(x&&x.message||x)}});

"""

INDEX = [
    ('<meta name="viewport" content="width=device-width,initial-scale=1">',
     '<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">\n<script src="native.js"></script>'),
    (re.compile(r'<link rel="preconnect"[^\n]*\n<link href="https://fonts\.googleapis\.com[^\n]*\n'), ""),
    ("</style>\n</head>", '</style>\n<link rel="stylesheet" href="native.css">\n</head>'),
    # The switch control is a haptics workaround for Safari; the app has real haptics.
    ('<input type="checkbox" switch id="hsw"', '<input type="checkbox" id="hsw"'),
    # Replaces the Google Calendar sync, which only works inside Claude.
    (re.compile(r"/\* -+ Home Screen widget sync -+.*?(?=/\* -+ reload safety)", re.S), ALERTS),
    ("Open this page signed in to Claude to save logs.", "Your saved logs could not be opened, so this was not saved."),
    ("Open this page signed in to Claude to see and save your logs.",
     "Your saved logs could not be opened. They are still on this iPhone. Close Little Bean fully and open it again."),
    ("That did not save. Check your connection and try again.", "That did not save. Check that this iPhone has free storage and try again."),
    ('<p class="note" style="grid-column:1/-1">Anyone you share this page with can see these details.</p>',
     '<div class="dgrid" style="grid-column:1/-1"><button type="button" class="btn" data-native="import">Import logs</button>'
     '<button type="button" class="btn" data-native="export">Export backup</button></div>'
     '<p class="note" style="grid-column:1/-1">Logs are kept on this iPhone. Deleting the app deletes them, so export a backup first.</p>'),
]
LEARN = [
    ("Saved to this page, so anyone you share it with can see them.", "Saved on this iPhone."),
    ("Open this page signed in to Claude to save memories.", "Your saved logs could not be opened, so memories cannot be saved."),
]


def convert(text, edits, name):
    for old, new in edits:
        found = len(old.findall(text)) if isinstance(old, re.Pattern) else text.count(old)
        if found != 1:
            sys.exit(f"{name}: expected one match, found {found}: {getattr(old, 'pattern', old)[:90]}")
        text = old.sub(lambda _: new, text) if isinstance(old, re.Pattern) else text.replace(old, new)
    return text


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    src = Path(sys.argv[1])
    index = convert((src / "index.html").read_text(), INDEX, "index.html")
    learn = convert((src / "learn.js").read_text(), LEARN, "learn.js")
    for bad in ("Google Calendar", "callTool", "fonts.googleapis"):
        if bad in index + learn:
            sys.exit(f"'{bad}' is still in the page")
    shutil.rmtree(OUT, ignore_errors=True)
    shutil.copytree(NATIVE, OUT)
    shutil.copytree(src / "illustrations", OUT / "illustrations")
    shutil.copy(src / "content.json", OUT / "content.json")
    (OUT / "index.html").write_text(index)
    (OUT / "learn.js").write_text(learn)
    print(f"Wrote {sum(p.is_file() for p in OUT.rglob('*'))} files to {OUT}")


if __name__ == "__main__":
    main()
