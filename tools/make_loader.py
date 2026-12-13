"""Builds the web loading screen and puts it in export_presets.cfg.

    python3 tools/make_loader.py

Writes web/loader_head.html (a bouncing neon puck over a synthwave skyline:
striped sun, wire mountains, a city, palms and a scrolling grid, all inline
SVG and CSS, a few kilobytes) and copies it into the Web preset's
html/head_include, escaped the way Godot's .cfg format wants.
"""
import math
import os
import random

ROOT = os.path.join(os.path.dirname(__file__), "..")
rnd = random.Random(5)
VW, HZ = 1600, 600  # SVG width, horizon y (the SVG is 1600 x 600, sky only)


def mountains(x0, x1, peak, stroke, seed, fill):
    r = random.Random(seed)
    pts = [(x0, HZ)]
    x = x0
    while x < x1:
        x += r.randint(40, 110)
        k = math.sin(math.pi * min(1.0, (x - x0) / (x1 - x0)))
        pts.append((min(x, x1), HZ - r.random() * peak * (0.35 + 0.65 * k)))
    pts.append((x1, HZ))
    p = " ".join(f"{a:.0f},{b:.0f}" for a, b in pts)
    return f'<polygon points="{p}" fill="{fill}" stroke="{stroke}" stroke-width="3" stroke-linejoin="round"/>'


def city(x0, x1, seed):
    r = random.Random(seed)
    out = []
    x = x0
    while x < x1:
        bw = r.randint(20, 54)
        mid = 1.0 - abs((x - x0) / (x1 - x0) - 0.5) * 1.7
        bh = r.randint(24, 70) + int(max(0.0, mid) * r.randint(40, 190))
        edge = "#FF4F8B" if r.random() < 0.5 else "#3FD7FF"
        out.append(f'<rect x="{x}" y="{HZ - bh}" width="{bw}" height="{bh}" fill="#0E0620"/>')
        out.append(f'<rect x="{x}" y="{HZ - bh}" width="{bw}" height="2" fill="{edge}"/>')
        for wy in range(HZ - bh + 8, HZ - 6, 11):
            for wx in range(x + 5, x + bw - 5, 9):
                if r.random() < 0.28:
                    c = r.choice(["#FFD36B", "#3FD7FF", "#FF8FB8"])
                    out.append(f'<rect x="{wx}" y="{wy}" width="3" height="4" fill="{c}"/>')
        x += bw + r.randint(2, 8)
    return "".join(out)


def palm(bx, h, lean, rim):
    by = HZ + 10
    top = (bx + lean * h * 0.42, by - h)
    ctrl = (bx + lean * h * 0.05, by - h * 0.55)
    trunk = f'<path d="M{bx - h * 0.035:.0f},{by} Q{ctrl[0]:.0f},{ctrl[1]:.0f} {top[0]:.0f},{top[1]:.0f} Q{ctrl[0] + h * 0.03:.0f},{ctrl[1]:.0f} {bx + h * 0.035:.0f},{by} Z" fill="#0B0618" stroke="{rim}" stroke-width="2"/>'
    leaves = []
    for ang, ln in zip([-168, -140, -112, -80, -52, -22, 6], [0.46, 0.52, 0.44, 0.36, 0.44, 0.52, 0.42]):
        a = math.radians(ang)
        L = h * ln
        ux, uy = math.cos(a), math.sin(a)
        tip = (top[0] + ux * L, top[1] + uy * L + L * 0.6)
        mid = (top[0] + ux * L * 0.55, top[1] + uy * L * 0.55 + L * 0.05)
        nx, ny = -uy * L * 0.12, ux * L * 0.12
        leaves.append(
            f'<path d="M{top[0]:.0f},{top[1]:.0f} Q{mid[0] + nx:.0f},{mid[1] + ny:.0f} {tip[0]:.0f},{tip[1]:.0f} '
            f'Q{mid[0] - nx * 0.5:.0f},{mid[1] - ny * 0.5:.0f} {top[0]:.0f},{top[1]:.0f} Z" fill="#0B0618" stroke="{rim}" stroke-width="2"/>')
    return trunk + "".join(leaves)


stars = "".join(
    f'<circle cx="{rnd.random() * VW:.0f}" cy="{(rnd.random() ** 1.7) * HZ * 0.75:.0f}" r="{rnd.choice([1, 1.3, 1.8])}" fill="#fff" opacity="{rnd.uniform(0.35, 1):.2f}"/>'
    for _ in range(110))
# Sun: a gradient disc, cut into slices that widen toward the bottom.
sun_r, sun_cx, sun_cy = 170, 800, HZ - 40
slices = []
y = sun_cy - sun_r
while y < sun_cy + sun_r:
    f = (y - (sun_cy - sun_r)) / (2 * sun_r)
    gap = 0 if f < 0.32 else (f - 0.32) / 0.68 * 13
    h = 22 - gap
    slices.append(f'<rect x="0" y="{y:.0f}" width="{VW}" height="{max(h, 3):.0f}"/>')
    y += 22
svg = (
    f'<svg id="np-sky" viewBox="0 0 {VW} {HZ}" preserveAspectRatio="xMidYMax slice" xmlns="http://www.w3.org/2000/svg">'
    '<defs><linearGradient id="g1" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="#05020C"/><stop offset=".55" stop-color="#1A0A3C"/><stop offset=".85" stop-color="#5A1666"/><stop offset="1" stop-color="#FF5C8A"/></linearGradient>'
    '<linearGradient id="g2" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="#FFE27A"/><stop offset=".45" stop-color="#FF9A4C"/><stop offset=".8" stop-color="#FF2F8E"/><stop offset="1" stop-color="#B23CFF"/></linearGradient>'
    '<radialGradient id="g3"><stop offset="0" stop-color="#FF3D8B" stop-opacity=".55"/><stop offset="1" stop-color="#FF3D8B" stop-opacity="0"/></radialGradient>'
    f'<clipPath id="c1">{"".join(slices)}</clipPath></defs>'
    f'<rect width="{VW}" height="{HZ}" fill="url(#g1)"/>{stars}'
    f'<circle cx="{sun_cx}" cy="{sun_cy}" r="{sun_r * 2.1:.0f}" fill="url(#g3)"/>'
    f'<circle cx="{sun_cx}" cy="{sun_cy}" r="{sun_r}" fill="url(#g2)" clip-path="url(#c1)"/>'
    + mountains(0, 560, 190, "#9B3CFF", 3, "#140828")
    + mountains(1040, VW, 170, "#9B3CFF", 4, "#140828")
    + mountains(60, 460, 120, "#3FD7FF", 5, "#0B0618")
    + city(1060, 1420, 21)
    + f'<rect y="{HZ - 3}" width="{VW}" height="3" fill="#FFB0D0"/>'
    + palm(150, 330, 0.35, "#FF4F8B") + palm(260, 230, 0.55, "#3FD7FF")
    + palm(1480, 310, -0.4, "#FF4F8B")
    + '</svg>'
)

css = """<style>
#status{background:#07040F !important;overflow:hidden;}
#status-splash,#status-progress{display:none !important;}
#np-bg{position:absolute;inset:0;overflow:hidden;background:#0B0618;}
#np-sky{position:absolute;left:0;right:0;top:0;height:62%;width:100%;}
#np-grid{position:absolute;left:-50%;right:-50%;top:62%;height:80%;transform-origin:50% 0;transform:perspective(320px) rotateX(62deg);
 background-image:linear-gradient(#FF4F8B 2px,transparent 2px),linear-gradient(90deg,#FF4F8B 2px,transparent 2px);background-size:60px 60px;
 animation:np-grid 1.6s linear infinite;opacity:.85;
 -webkit-mask-image:linear-gradient(to bottom,rgba(0,0,0,.15),#000 35%);mask-image:linear-gradient(to bottom,rgba(0,0,0,.15),#000 35%);}
#np-haze{position:absolute;left:0;right:0;top:calc(62% - 30px);height:60px;background:radial-gradient(ellipse at 50% 50%,rgba(255,92,138,.55),rgba(255,92,138,0) 70%);}
@keyframes np-grid{from{background-position:0 0;}to{background-position:0 60px;}}
#np-loader{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;padding-bottom:9vh;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;color:#F6EEFF;user-select:none;}
#np-stage{position:relative;width:180px;height:190px;}
#np-puck{position:absolute;left:50%;bottom:34px;width:86px;height:30px;margin-left:-43px;border-radius:50%;
 background:radial-gradient(ellipse at 50% 35%,#ffffff 0%,#d9f7ff 30%,#3FD7FF 62%,#1b6f8f 100%);
 box-shadow:0 0 18px 4px rgba(63,215,255,.75),0 0 46px 10px rgba(255,79,139,.35);
 animation:np-bounce .9s cubic-bezier(.33,0,.67,1) infinite;}
#np-puck:after{content:"";position:absolute;left:12px;right:12px;top:6px;height:8px;border-radius:50%;border:2px solid rgba(255,255,255,.85);}
#np-shadow{position:absolute;left:50%;bottom:22px;width:120px;height:18px;margin-left:-60px;border-radius:50%;
 background:radial-gradient(ellipse,rgba(255,79,139,.75),rgba(255,79,139,0) 70%);animation:np-shadow .9s cubic-bezier(.33,0,.67,1) infinite;}
#np-floor{position:absolute;left:0;right:0;bottom:30px;height:3px;background:#FF4F8B;box-shadow:0 0 12px 2px #FF4F8B;border-radius:2px;}
@keyframes np-bounce{0%,100%{transform:translateY(0) scale(1.18,.78);}12%{transform:translateY(-20px) scale(.92,1.08);}50%{transform:translateY(-130px) scale(1,1);}88%{transform:translateY(-20px) scale(.92,1.08);}}
@keyframes np-shadow{0%,100%{transform:scale(1);opacity:1;}50%{transform:scale(.45);opacity:.35;}}
#np-word{margin-top:18px;font-weight:700;letter-spacing:.5em;font-size:15px;color:#E6D8FF;padding-left:.5em;text-shadow:0 0 8px #000;}
#np-bar{margin-top:14px;width:220px;height:4px;background:#2C1F4D;border-radius:2px;overflow:hidden;}
#np-fill{height:100%;width:0;background:linear-gradient(90deg,#FF4F8B,#3FD7FF);box-shadow:0 0 8px #3FD7FF;transition:width .2s;}
</style>"""

js = """<script>
document.addEventListener('DOMContentLoaded',function(){
 var st=document.getElementById('status'); if(!st) return;
 var bg=document.createElement('div'); bg.id='np-bg';
 bg.innerHTML='__SVG__<div id="np-haze"></div><div id="np-grid"></div>';
 st.appendChild(bg);
 var d=document.createElement('div'); d.id='np-loader';
 d.innerHTML='<div id="np-stage"><div id="np-floor"></div><div id="np-shadow"></div><div id="np-puck"></div></div><div id="np-word">LOADING</div><div id="np-bar"><div id="np-fill"></div></div>';
 st.appendChild(d);
 var pr=document.getElementById('status-progress'), f=document.getElementById('np-fill'), w=document.getElementById('np-word'), dots=0;
 setInterval(function(){ if(pr && pr.max>0 && pr.value>0){ f.style.width=Math.min(100,100*pr.value/pr.max)+'%'; } else { f.style.width='12%'; }
  dots=(dots+1)%4; w.textContent='LOADING'+'.'.repeat(dots); },300);
});
</script>""".replace("__SVG__", svg.replace("'", "\\'"))

html = css + "\n" + js + "\n"
open(os.path.join(ROOT, "web", "loader_head.html"), "w").write(html)

cfg_path = os.path.join(ROOT, "export_presets.cfg")
cfg = open(cfg_path).read()
i = cfg.index('html/head_include="') + len('html/head_include="')
j = cfg.index('"\nhtml/', i)
cfg = cfg[:i] + html.replace("\\", "\\\\").replace('"', '\\"') + cfg[j:]
open(cfg_path, "w").write(cfg)
print("loader:", len(html), "bytes")
