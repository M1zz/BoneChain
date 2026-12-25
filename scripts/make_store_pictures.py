#!/usr/bin/env python3
"""스토어 그림(스크린샷 · 헤더 · 검색 결과)과 소개 페이지 그림을 만든다: HTML → 헤드리스 Chrome.

사용법: python3 scripts/make_store_pictures.py [ko|en]    (원본은 scripts/take_screenshots.sh 가 찍는다)
글은 상자를 넘으면 줄이고, 끝까지 안 맞으면 그림을 만들지 않고 멈춘다.
"""
import pathlib, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHOTS = ROOT / "docs" / "screenshots"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
STORE = {"ko": "ko", "en": "en-US"}
TEXT = {
    "01-map": {"ko": ("어디 있는지<br>몸에서 찾아 외우기", "뼈에서 근육, 장기까지 따라갑니다"),
               "en": ("Find it<br>on the body", "From bone to muscle to organ")},
    "02-closeup": {"ko": ("돋보기를 누르면<br>크게, 이름까지", "부분마다 번호와 이름이 있습니다"),
                   "en": ("See each part<br>up close", "Numbered and named in Korean")},
    "03-body": {"ko": ("머리부터 다리까지<br>여섯 부위", "서른세 가지를 하나씩 채웁니다"),
                "en": ("Six regions,<br>head to leg", "33 conditions to work through")},
    "04-relation": {"ko": ("헷갈리는 둘을<br>나란히", "협심증과 심근경색, 무엇이 다를까"),
                    "en": ("Compare<br>look-alikes", "Angina and MI, side by side")},
    "05-subjects": {"ko": ("과목별로<br>골라 외우기", "기본간호부터 용어까지 열두 묶음"),
                    "en": ("Pick a subject<br>and start", "Twelve sets, explained in Korean")},
}
# 검색 결과는 스크린샷 1장과 같은 이야기, 헤더는 한 가지 약속. 눈썹글은 검색창에 치는 말이다.
SEARCH = {"ko": "간호학과 암기", "en": "Nursing anatomy"}
HEADER = {"ko": ("간호 해부생리", "몸의 지도로<br>외우는 간호"), "en": ("Nursing anatomy", "Learn nursing<br>on a body map")}

CSS = """*{margin:0;padding:0;box-sizing:border-box}html,body{width:%dpx;height:%dpx;overflow:hidden}
body{background:#FBF3EA;position:relative;font-family:-apple-system,"Apple SD Gothic Neo",sans-serif;word-break:keep-all}
.text{position:absolute;display:flex;flex-direction:column;justify-content:center}
.eyebrow{font-weight:700;color:#146B63}.headline{font-weight:800;color:#2A1719;letter-spacing:-.03em;line-height:1.16}
.sub{font-weight:500;color:#6B5A58;line-height:1.35}
.device{position:absolute;background:#17171a;box-shadow:0 .03em .09em rgba(42,23,25,.35)}.device img{width:100%%;display:block}"""
FIT = """<script>
const box=document.querySelector('.text'),h=document.querySelector('.headline'),s=document.querySelector('.sub');
const lines=e=>Math.round(e.getBoundingClientRect().height/parseFloat(getComputedStyle(e).lineHeight));
const bad=()=>box.scrollHeight>box.clientHeight+1||box.scrollWidth>box.clientWidth+1||lines(h)>2||(s&&lines(s)>1&&box.dataset.sub=='1');
let n=+h.dataset.max;h.style.fontSize=n+'px';while(n>+h.dataset.min&&bad()){n-=4;h.style.fontSize=n+'px'}
document.body.dataset.state=bad()?'overflow':'fits'</script>"""


def device(image, left, top, width, tablet=False, rotate=0):
    pad, radius = (0.022, 0.045) if tablet else (0.026, 0.135)
    return (f'<div class="device" style="left:{left}px;top:{top}px;width:{width}px;padding:{width*pad}px;font-size:{width}px;'
            f'border-radius:{width*radius}px;transform:rotate({rotate}deg)"><img src="{image.as_uri()}" style="border-radius:{width*(radius-pad)}px"></div>')


def text(box, headline, size, eyebrow=None, sub=None, small=0, center=True, one_line_sub=True):
    l, t, w, h = box
    align = "align-items:center;text-align:center" if center else ""
    parts = [f'<div class="eyebrow" style="font-size:{small}px;margin-bottom:{small*.3}px">{eyebrow}</div>' if eyebrow else "",
             f'<div class="headline" data-max="{size}" data-min="{int(size*.6)}">{headline}</div>',
             f'<div class="sub" style="font-size:{small}px;margin-top:{small*.5}px">{sub}</div>' if sub else ""]
    return f'<div class="text" data-sub="{int(one_line_sub)}" style="left:{l}px;top:{t}px;width:{w}px;height:{h}px;{align}">{"".join(parts)}</div>'


def render(lang, body, size, out):
    W, H = size
    page = pathlib.Path(tempfile.gettempdir()) / f"bonechain-{lang}-{out.parent.name}-{out.stem}.html"
    page.write_text(f'<!doctype html><html lang="{lang}"><meta charset="utf-8"><style>{CSS % size}</style><body>{body}{FIT}</body></html>', encoding="utf-8")
    base = [CHROME, "--headless=new", f"--window-size={W},{H}", "--force-device-scale-factor=1", "--hide-scrollbars",
            "--disable-gpu", f"--user-data-dir={tempfile.gettempdir()}/bonechain-chrome-{lang}", "--allow-file-access-from-files", "--virtual-time-budget=2000"]
    dom = subprocess.run(base + ["--dump-dom", page.as_uri()], capture_output=True, text=True, timeout=60).stdout
    if 'data-state="fits"' not in dom:
        raise SystemExit(f"글이 자리를 넘는다: {lang} {out.name}")
    out.parent.mkdir(parents=True, exist_ok=True)
    # Chrome 은 가끔 그리지 못하고 끝난다. 세 번까지 한다.
    for _ in range(3):
        try:
            if subprocess.run(base + [f"--screenshot={out}", page.as_uri()], capture_output=True, timeout=60).returncode == 0:
                break
        except subprocess.TimeoutExpired:
            pass
    else:
        raise SystemExit(f"Chrome 이 그리지 못했다: {out}")
    print(out.relative_to(ROOT))


for lang in sys.argv[1:] or list(STORE):
    locale = STORE[lang]
    phone = lambda name: SHOTS / "raw" / "iphone" / lang / f"{name}.png"
    for name, by_lang in TEXT.items():
        headline, sub = by_lang[lang]
        render(lang, text((60, 90, 1122, 560), headline, 124, sub=sub, small=56) + device(phone(name), 176, 690, 890),
               (1242, 2688), SHOTS / "marketing" / locale / f"{name}.png")
        render(lang, text((100, 70, 1864, 500), headline, 140, sub=sub, small=64)
               + device(SHOTS / "raw" / "ipad" / lang / f"{name}.png", 262, 600, 1540, tablet=True),
               (2064, 2752), SHOTS / "marketing" / locale / f"{name}-ipad.png")
    creative = SHOTS / "creative" / locale
    # 글은 Apple 템플릿의 안전 영역 안에만: 헤더 (1097,493)-(2743,1154), 검색 결과 (836,765)-(3004,1795)
    eyebrow, headline = HEADER[lang]
    render(lang, device(phone("03-body"), 260, 250, 680, rotate=-8) + device(phone("02-closeup"), 2900, 250, 680, rotate=8)
           + text((1097, 493, 1646, 661), headline, 220, eyebrow=eyebrow, small=84), (3840, 1646), creative / "header.png")
    headline, sub = TEXT["01-map"][lang]
    render(lang, device(phone("01-map"), 2140, 420, 960)
           + text((836, 765, 1230, 1030), headline, 220, eyebrow=SEARCH[lang], sub=sub, small=80, center=False, one_line_sub=False),
           (3840, 2560), creative / "search.png")
    img = ROOT / "docs" / "img"
    img.mkdir(exist_ok=True)
    for name, short in (("01-map", "map"), ("02-closeup", "closeup")):
        subprocess.run(["sips", "-s", "format", "jpeg", "-Z", "1400", str(phone(name)), "--out", str(img / f"{short}-{lang}.jpg")], check=True, capture_output=True)
