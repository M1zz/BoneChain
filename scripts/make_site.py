#!/usr/bin/env python3
"""소개 · 지원 · 개인정보 페이지(docs/, docs/en/)를 만든다. 사용법: python3 scripts/make_site.py"""
import pathlib

DOCS = pathlib.Path(__file__).resolve().parent.parent / "docs"
BASE = "https://m1zz.github.io/BoneChain/"
ISSUES = "https://github.com/M1zz/BoneChain/issues/new"
CSS = """:root{--bg:#fff;--card:#FBF3EA;--ink:#2A1719;--soft:#6B5A58;--accent:#146B63}
@media(prefers-color-scheme:dark){:root{--bg:#1E1113;--card:#2F1D20;--ink:#F7EDE4;--soft:#C4B2AC;--accent:#6CC5BA}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.75 -apple-system,"Apple SD Gothic Neo","Noto Sans KR",system-ui,sans-serif;word-break:keep-all}
main{max-width:720px;margin:0 auto;padding:48px 20px 72px}h1{font-size:32px;line-height:1.3;margin:0 0 8px}h2{font-size:21px;margin:36px 0 8px}
.sub{color:var(--soft);margin:0 0 28px}.box{background:var(--card);border-radius:18px;padding:18px 22px}.shots{display:flex;gap:12px;margin:28px 0}.shots img{width:calc(50% - 6px);border-radius:18px}
a{color:var(--accent)}nav{margin-top:48px;color:var(--soft)}nav a{margin-right:14px}"""

NAMES = {"ko": "간호 암기", "en": "Nursing Recall"}
NAV = {"ko": ("소개", "지원", "개인정보처리방침", "English"), "en": ("About", "Support", "Privacy", "한국어")}
PAGES = {
    ("ko", "index"): ("몸의 지도로 외우는 간호", "뼈에서 근육, 장기, 증상까지 이어서 외웁니다", """
<div class="shots"><img src="{root}img/map-ko.jpg" alt="흉부 지도에서 심장을 고른 화면"><img src="{root}img/closeup-ko.jpg" alt="심장을 크게 본 화면"></div>
<h2>몸을 돌아다니며</h2><p>머리와 목, 흉부, 복부, 골반, 팔, 다리의 87곳을 하나씩 찾아갑니다. 돋보기를 누르면 그곳이 크게 보이고 부분마다 이름과 설명이 나옵니다.</p>
<h2>이유까지 이어서</h2><p>어느 뼈 아래 어떤 근육과 장기가 있고, 거기가 다치면 왜 그 증상이 생기는지, 간호는 왜 그렇게 하는지를 한 줄로 잇습니다.</p>
<h2>잊기 전에 다시</h2><p>외운 것은 잊어버릴 때쯤 복습으로 돌아옵니다. 틀린 것은 다음 날 다시 나옵니다.</p>
<h2>알아 두세요</h2><p class="box">기본 내용은 전공자 감수를 받지 않은 초안입니다. 시험과 실습 전에 교재와 기관 지침으로 확인하세요. 환자 처치의 근거로 쓰지 마세요.</p>"""),
    ("ko", "support"): ("지원", "간호 암기를 쓰다 궁금한 점", """
<p class="box">잘못된 내용, 안 되는 기능, 더 외우고 싶은 것을 알려 주세요.<br><a href="{issues}">문의 남기기 (GitHub)</a><br>누구나 볼 수 있는 곳이니 이름, 연락처, 환자 정보는 적지 마세요.</p>
<h2>외웠다고 표시하려면?</h2><p>지도에서 돋보기를 눌러 크게 본 뒤 오른쪽 위 초록 체크를 누릅니다. 다시 누르면 풀립니다.</p>
<h2>외웠다고 했는데 왜 또 나오나요?</h2><p>기억은 시간이 지나면 흐려집니다. 잊기 전에 한 번 더 떠올리도록 다시 보여 줍니다.</p>
<h2>내 그림을 붙일 수 있나요?</h2><p>항목을 열고 그림에서 사진을 고르면 됩니다. 사진은 기기에만 남습니다.</p>
<h2>기록을 지우려면?</h2><p>첫 화면 오른쪽 위 점 세 개를 누르고 학습 기록 지우기를 고릅니다.</p>"""),
    ("ko", "privacy"): ("개인정보처리방침", "2026년 12월 26일부터 적용", """
<p class="box"><b>간호 암기는 개인정보를 모으지 않습니다.</b> 계정, 광고, 분석 도구가 없습니다.</p>
<h2>기기에 저장하는 것</h2><p>학습 기록, 직접 만든 내용, 직접 붙인 사진은 앱 안에만 저장되고 개발자에게 보내지 않습니다. 기기 백업을 켜 두었다면 Apple의 백업에 함께 들어갈 수 있습니다.</p>
<h2>사진</h2><p>직접 고른 사진 한 장만 앱에 복사합니다. 다른 사진은 볼 수 없습니다.</p>
<h2>바깥 링크</h2><p>교재 링크를 누르면 브라우저에서 OpenStax가 열리고, 그 뒤는 그 사이트의 방침을 따릅니다.</p>
<h2>지우기</h2><p>앱을 삭제하면 기기에 저장된 것이 모두 사라집니다. 학습 기록만 지우려면 앱의 학습 기록 지우기를 쓰세요.</p>
<h2>문의</h2><p><a href="{issues}">GitHub</a>에 남겨 주세요. 공개된 곳이니 개인정보는 적지 마세요.</p>"""),
    ("en", "index"): ("Nursing, learned on a map of the body", "From bone to muscle, organ and symptom", """
<div class="shots"><img src="{root}img/map-en.jpg" alt="The heart selected on the chest map"><img src="{root}img/closeup-en.jpg" alt="Close-up of the heart"></div>
<h2>Move around the body</h2><p>Visit 87 places in the head and neck, chest, abdomen, pelvis, arm and leg. Tap the magnifier to see a place up close with its parts named.</p>
<h2>Know why</h2><p>Each chain links a landmark to the muscle and organ beneath it, the symptoms that follow when it is harmed, and the nursing care.</p>
<h2>Review before you forget</h2><p>What you learn comes back about when you would forget it. What you miss comes back the next day.</p>
<h2>Good to know</h2><p class="box">Explanations are written in Korean, with the original English medical terms beside them. The built-in content is a draft that has not been reviewed by a nursing professional. Check it against your textbook and local guidelines, and do not use it for patient care.</p>"""),
    ("en", "support"): ("Support", "Questions about Nursing Recall", """
<p class="box">Tell us about wrong content, something that does not work, or a topic you want.<br><a href="{issues}">Send a question (GitHub)</a><br>Anyone can read it, so leave out names, contact details and patient information.</p>
<h2>How do I mark something as memorized?</h2><p>Tap the magnifier on the map, then the green check at the top right. Tap it again to take the mark away.</p>
<h2>Why does a memorized item come back?</h2><p>Memory fades. The app brings an item back so you recall it once more before it is gone.</p>
<h2>Is the content in English?</h2><p>Buttons and menus are in English. Explanations are in Korean, with the English medical terms beside them.</p>
<h2>Can I add my own picture?</h2><p>Open an item and choose a photo on its picture page. It stays on your device.</p>
<h2>How do I erase my progress?</h2><p>Tap the three dots on the first screen and choose to erase the study record.</p>"""),
    ("en", "privacy"): ("Privacy Policy", "Effective December 26, 2026", """
<p class="box"><b>Nursing Recall does not collect personal data.</b> There are no accounts, ads or analytics.</p>
<h2>What stays on your device</h2><p>Your progress, the chains you write and the pictures you add are stored inside the app and are never sent to the developer. If you back up your device, they may be part of that Apple backup.</p>
<h2>Photos</h2><p>The app copies only the picture you choose. It cannot see the rest of your library.</p>
<h2>Outside links</h2><p>The textbook link opens OpenStax in your browser, where that site's own policy applies.</p>
<h2>Deleting</h2><p>Deleting the app removes everything it stored on the device. To erase only your study record, use the option in the app.</p>
<h2>Contact</h2><p>Write to us on <a href="{issues}">GitHub</a>. It is public, so leave out personal details.</p>"""),
}


def path(lang, page):
    return ("" if lang == "ko" else "en/") + ("" if page == "index" else page + ".html")


for (lang, page), (title, sub, body) in PAGES.items():
    root = "" if lang == "ko" else "../"
    about, support, privacy, switch = NAV[lang]
    back = ("en/" if lang == "ko" else "../") + page + ".html"
    html = f"""<!DOCTYPE html>
<html lang="{lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title} | {NAMES[lang]}</title><meta name="description" content="{sub}">
<link rel="canonical" href="{BASE}{path(lang, page)}">
<link rel="alternate" hreflang="ko" href="{BASE}{path('ko', page)}"><link rel="alternate" hreflang="en" href="{BASE}{path('en', page)}">
<style>{CSS}</style></head><body><main><h1>{title}</h1><p class="sub">{sub}</p>{body.format(root=root, issues=ISSUES)}
<nav><a href="index.html">{about}</a><a href="support.html">{support}</a><a href="privacy.html">{privacy}</a><a href="{back}">{switch}</a></nav></main></body></html>
"""
    out = DOCS / ("" if lang == "ko" else "en") / f"{page}.html"
    out.parent.mkdir(exist_ok=True)
    out.write_text(html, encoding="utf-8")
