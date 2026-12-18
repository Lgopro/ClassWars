#!/usr/bin/env python3
"""Generates the original SVG emblem set used on cards, units and class badges.
All shapes are drawn here from scratch (no third-party artwork). Output: assets/icons/*.svg
Run from the project root: python3 tools/gen_icons.py
"""
import json, os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "icons")
W = "#ffffff"

def svg(body, vb=64):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {vb} {vb}" width="256" height="256">{body}</svg>'

def P(d, fill=W, extra=""):
    return f'<path d="{d}" fill="{fill}" {extra}/>'

def S(d, w=4, extra=""):
    col = "" if 'stroke="' in extra else f'stroke="{W}" '
    return f'<path d="{d}" fill="none" {col}stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'

def C(cx, cy, r, fill=W, extra=""):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" {extra}/>'

def ring(cx, cy, r, w=4):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{W}" stroke-width="{w}"/>'

def rot(body, a, cx=32, cy=32):
    return f'<g transform="rotate({a} {cx} {cy})">{body}</g>'

G = {}
G["sword"] = rot(P("M27 2 L37 2 L37 38 L32 44 L27 38 Z") + P("M30.5 6 h3 v30 h-3 Z", "#000", 'opacity="0.25"') + P("M16 38 h32 v6 h-32 Z") + P("M28.5 44 h7 v12 h-7 Z") + C(32, 59, 4.5), 45)
G["dagger"] = rot(P("M32 8 L39 20 L38 38 H26 L25 20 Z") + P("M18 38 h28 v6 h-28 Z") + P("M28.5 44 h7 v11 h-7 Z") + C(32, 58, 4), 45)
G["spear"] = rot(P("M32 4 L39 18 L32 24 L25 18 Z") + P("M30 22 h4 v38 h-4 Z") + P("M26 22 h12 v3 h-12 Z"), 30)
G["shield"] = P("M32 5 L54 12 C54 34 46 50 32 59 C18 50 10 34 10 12 Z") + P("M32 13 L46 17.5 C46 33 41 44 32 50.5 Z", "#000", 'opacity="0.25"')
G["tower"] = P("M16 58 L18 22 L46 22 L48 58 Z") + P("M14 10 h8 v8 h5 v-8 h10 v8 h5 v-8 h8 v14 h-36 Z") + P("M28 58 v-10 a4 4 0 0 1 8 0 v10 Z", "#000", 'opacity="0.35"') + P("M30 30 h4 v8 h-4 Z", "#000", 'opacity="0.35"')
G["bow"] = S("M20 6 C48 14 48 50 20 58", 5) + S("M20 6 L20 58", 1.8) + S("M10 32 L50 32", 3) + P("M56 32 L46 26 L48 32 L46 38 Z") + S("M10 32 L5 27 M10 32 L5 37", 2.5)
G["arrow"] = rot(S("M32 58 L32 12", 4) + P("M32 2 L40 16 L32 13 L24 16 Z") + P("M32 50 L24 60 L26 50 L32 44 Z") + P("M32 50 L40 60 L38 50 L32 44 Z"), 45)
G["volley"] = "".join(rot(S("M32 56 L32 16", 3) + P("M32 6 L38 18 L32 16 L26 18 Z") + S("M32 52 L27 58 M32 52 L37 58", 2), a, 32, 40) for a in (-25, 0, 25))
G["target"] = ring(32, 32, 26, 4) + ring(32, 32, 16, 4) + C(32, 32, 6)
G["staff"] = S("M24 60 L40 18", 5) + C(42, 13, 9) + P("M42 0 L44 9 L53 11 L44 13 L42 22 L40 13 L31 11 L40 9 Z", "#000", 'opacity="0.3"')
G["orb"] = C(32, 32, 24) + P("M18 30 C20 18 34 12 44 18 C36 16 26 20 22 32 Z", "#000", 'opacity="0.3"') + C(24, 22, 4, "#000", 'opacity="0.25"')
G["gem"] = P("M32 58 L6 24 L18 8 L46 8 L58 24 Z") + P("M6 24 L58 24 L32 58 Z", "#000", 'opacity="0.18"') + P("M18 8 L26 24 L32 8 L38 24 L46 8", "none", f'stroke="#000" stroke-opacity="0.35" stroke-width="2"')
G["mirror"] = f'<ellipse cx="32" cy="26" rx="17" ry="21" fill="none" stroke="{W}" stroke-width="5"/>' + P("M29 46 h6 v14 h-6 Z") + P("M24 18 L30 12 M22 26 L34 14", "none", f'stroke="{W}" stroke-width="3" stroke-linecap="round"')
G["flame"] = P("M32 60 C14 60 8 44 16 32 C18 40 22 42 24 40 C20 28 26 14 36 4 C34 16 44 22 48 32 C52 40 50 60 32 60 Z") + P("M32 58 C24 58 22 50 26 44 C28 48 31 48 32 46 C32 40 36 36 40 34 C40 42 44 46 42 52 C40 56 36 58 32 58 Z", "#000", 'opacity="0.28"')
G["frost"] = "".join(rot(S("M32 4 L32 60", 4) + S("M32 14 L25 7 M32 14 L39 7 M32 50 L25 57 M32 50 L39 57", 3), a) for a in (0, 60, 120))
G["lightning"] = P("M38 2 L14 36 L30 36 L24 62 L50 24 L34 24 L42 2 Z")
G["skull"] = P("M32 4 C16 4 8 16 8 28 C8 38 14 42 18 44 L18 54 L46 54 L46 44 C50 42 56 38 56 28 C56 16 48 4 32 4 Z") + C(22, 30, 6, "#000", 'opacity="0.6"') + C(42, 30, 6, "#000", 'opacity="0.6"') + P("M32 36 L28 44 L36 44 Z", "#000", 'opacity="0.6"') + P("M24 54 v6 h4 v-6 M30 54 v6 h4 v-6 M36 54 v6 h4 v-6")
G["potion"] = P("M26 4 h12 v4 h-2 v12 C48 24 54 34 50 46 C46 58 18 58 14 46 C10 34 16 24 28 20 V8 h-2 Z") + P("M15 40 C24 36 40 44 49 40 C48 52 40 56 32 56 C24 56 16 52 15 40 Z", "#000", 'opacity="0.3"')
G["flask"] = P("M24 4 h16 v4 h-3 v16 L54 54 C56 58 54 60 50 60 H14 C10 60 8 58 10 54 L27 24 V8 h-3 Z") + P("M17 44 H47 L52 55 C53 57 52 58 50 58 H14 C12 58 11 57 12 55 Z", "#000", 'opacity="0.3"')
G["cauldron"] = P("M8 26 H56 V30 C56 46 46 56 32 56 C18 56 8 46 8 30 Z") + P("M14 56 L10 62 M50 56 L54 62", "none", f'stroke="{W}" stroke-width="4"') + C(24, 18, 5) + C(36, 14, 4) + C(30, 6, 3) + C(44, 20, 3)
G["leaf"] = P("M10 54 C6 26 26 6 58 6 C58 38 38 58 10 54 Z") + S("M10 54 L44 20", 3, 'stroke="#000" stroke-opacity="0.35"')
G["tree"] = C(32, 22, 18) + C(18, 32, 12) + C(46, 32, 12) + P("M28 36 h8 v24 h-8 Z") + P("M20 60 h24 v2 h-24 Z")
G["wolf"] = P("M10 6 L24 20 L40 20 L54 6 L52 30 C52 42 44 50 38 60 L26 60 C20 50 12 42 12 30 Z") + P("M22 32 L28 30 L27 35 Z M42 32 L36 30 L37 35 Z", "#000", 'opacity="0.6"') + P("M28 52 L32 58 L36 52 Z", "#000", 'opacity="0.6"')
G["bird"] = P("M32 30 C22 14 10 12 2 14 C12 18 18 26 22 34 C14 32 8 34 4 38 C14 38 22 40 28 44 L26 58 L32 52 L38 58 L36 44 C42 40 50 38 60 38 C56 34 50 32 42 34 C46 26 52 18 62 14 C54 12 42 14 32 30 Z") + C(32, 28, 4)
G["spider"] = C(32, 22, 8) + f'<ellipse cx="32" cy="40" rx="11" ry="14" fill="{W}"/>' + "".join(S(d, 3) for d in ["M24 32 L12 22 L6 28", "M24 38 L8 36 L4 44", "M24 44 L10 50 L8 58", "M26 48 L18 58 L18 62", "M40 32 L52 22 L58 28", "M40 38 L56 36 L60 44", "M40 44 L54 50 L56 58", "M38 48 L46 58 L46 62"])
G["dragon"] = P("M6 40 C10 22 22 10 34 8 C30 14 30 18 32 22 C40 14 50 12 60 14 C52 18 48 24 46 30 C54 30 58 34 60 38 C52 36 46 38 42 42 C40 50 34 56 24 58 C28 52 28 48 24 44 C18 46 12 46 6 40 Z") + C(38, 24, 2.5, "#000", 'opacity="0.6"')
G["bat"] = P("M32 24 L28 16 L30 26 C22 18 10 18 2 24 C8 26 12 30 12 36 C16 32 22 32 24 38 C26 34 28 34 32 40 C36 34 38 34 40 38 C42 32 48 32 52 36 C52 30 56 26 62 24 C54 18 42 18 34 26 L36 16 Z")
G["turtle"] = P("M12 40 C12 24 22 14 34 14 C46 14 54 24 54 40 Z") + C(58, 36, 5) + P("M14 40 h40 v4 h-40 Z") + P("M16 44 h7 v8 h-7 Z M42 44 h7 v8 h-7 Z") + P("M24 26 h18 M20 34 h26 M33 16 v24", "none", 'stroke="#000" stroke-opacity="0.3" stroke-width="2.5"')
G["horseshoe"] = S("M18 56 L16 32 C16 18 22 8 32 8 C42 8 48 18 48 32 L46 56", 9) + "".join(C(x, y, 1.8, "#000", 'opacity="0.5"') for x, y in [(17, 44), (18, 30), (24, 16), (40, 16), (46, 30), (47, 44)])
G["helmet"] = P("M32 4 C18 4 10 16 10 32 L10 54 C10 58 14 60 18 60 L46 60 C50 60 54 58 54 54 L54 32 C54 16 46 4 32 4 Z") + P("M16 28 h32 v6 h-32 Z M30 34 h4 v20 h-4 Z", "#000", 'opacity="0.55"') + P("M30 4 h4 v-4 h-4 Z")
G["crown"] = P("M6 20 L18 34 L32 10 L46 34 L58 20 L52 50 H12 Z") + P("M12 52 h40 v6 h-40 Z") + C(6, 18, 4) + C(32, 8, 4) + C(58, 18, 4) + C(32, 40, 4, "#000", 'opacity="0.3"')
G["book"] = P("M32 14 C24 8 14 8 4 10 V52 C14 50 24 50 32 56 Z") + P("M32 14 C40 8 50 8 60 10 V52 C50 50 40 50 32 56 Z", W, 'opacity="0.8"') + S("M10 20 C16 19 22 19 26 21 M10 28 C16 27 22 27 26 29 M10 36 C16 35 22 35 26 37", 2, 'stroke="#000" stroke-opacity="0.3"')
G["scroll"] = P("M14 10 H48 C52 10 54 14 54 18 V46 H22 V18 C22 14 18 10 14 10 Z") + C(14, 16, 7) + P("M18 46 H58 C58 54 54 58 50 58 H26 C22 58 18 54 18 46 Z") + S("M28 22 H46 M28 30 H46 M28 38 H42", 2.5, 'stroke="#000" stroke-opacity="0.35"')
G["mask"] = P("M4 22 C16 16 26 18 32 24 C38 18 48 16 60 22 C60 38 50 46 40 44 C36 42 34 38 32 36 C30 38 28 42 24 44 C14 46 4 38 4 22 Z") + C(19, 30, 5, "#000", 'opacity="0.7"') + C(45, 30, 5, "#000", 'opacity="0.7"')
G["gear"] = "".join(rot(P("M28 2 h8 v10 h-8 Z"), a) for a in range(0, 360, 45)) + C(32, 32, 20) + C(32, 32, 8, "#000", 'opacity="0.5"')
G["club"] = rot(P("M26 36 L30 60 L34 60 L38 36 Z") + f'<ellipse cx="32" cy="22" rx="12" ry="18" fill="{W}"/>' + P("M20 14 l-6 -2 l4 6 Z M44 14 l6 -2 l-4 6 Z M22 28 l-7 1 l6 4 Z M42 28 l7 1 l-6 4 Z M32 4 l-2 -4 l4 0 Z"), 35)
G["axe"] = rot(P("M29 4 h6 v58 h-6 Z") + P("M35 8 C46 4 56 8 60 14 C54 22 54 34 60 42 C56 48 46 52 35 48 Z") + P("M29 12 C22 10 14 14 10 20 C14 24 14 30 10 34 C14 38 22 40 29 38 Z"), 20)
G["wing"] = P("M6 56 C8 30 24 10 58 6 C52 12 50 16 48 20 C54 20 56 22 58 24 C50 26 46 30 44 34 C50 34 52 36 54 40 C44 42 38 46 34 52 C36 52 38 54 38 56 C28 54 16 54 6 56 Z")
G["halo"] = f'<ellipse cx="32" cy="16" rx="20" ry="7" fill="none" stroke="{W}" stroke-width="4"/>' + C(32, 40, 12) + P("M14 62 C14 52 22 50 32 50 C42 50 50 52 50 62 Z")
G["sun"] = C(32, 32, 13) + "".join(rot(P("M30 2 h4 l2 10 h-8 Z"), a) for a in range(0, 360, 30))
G["candle"] = P("M24 26 h16 v34 h-16 Z") + P("M32 4 C26 12 26 18 32 22 C38 18 38 12 32 4 Z") + P("M31 22 h2 v4 h-2 Z") + P("M24 30 C28 32 30 30 32 34 V40 C30 38 28 40 24 36 Z", "#000", 'opacity="0.25"')
G["drop"] = P("M32 4 C26 18 12 30 12 42 C12 54 22 60 32 60 C42 60 52 54 52 42 C52 30 38 18 32 4 Z") + P("M22 42 C22 48 26 52 30 52", "none", 'stroke="#000" stroke-opacity="0.35" stroke-width="3" stroke-linecap="round"')
G["demon"] = P("M8 4 C10 16 14 22 20 24 C14 30 14 42 20 50 C24 56 28 60 32 60 C36 60 40 56 44 50 C50 42 50 30 44 24 C50 22 54 16 56 4 C50 12 44 16 38 18 C34 16 30 16 26 18 C20 16 14 12 8 4 Z") + P("M20 34 L28 36 L26 40 Z M44 34 L36 36 L38 40 Z", "#000", 'opacity="0.7"') + P("M26 48 L32 52 L38 48", "none", 'stroke="#000" stroke-opacity="0.6" stroke-width="2.5"')
G["banner"] = P("M12 4 h4 v58 h-4 Z") + P("M16 8 H54 L46 20 L54 32 H16 Z") + C(14, 4, 4)
G["horn"] = P("M4 14 C8 12 12 14 14 16 C24 26 36 32 50 32 L50 28 C54 28 60 34 60 40 C60 48 54 54 48 54 L48 48 C30 46 14 36 6 22 C4 20 3 16 4 14 Z") + S("M24 28 L20 36 M36 36 L34 44", 3, 'stroke="#000" stroke-opacity="0.35"')
G["slime"] = P("M8 54 C4 54 4 48 8 46 C8 30 18 14 32 14 C46 14 56 30 56 46 C60 48 60 54 56 54 Z") + C(24, 36, 5, "#000", 'opacity="0.6"') + C(40, 36, 5, "#000", 'opacity="0.6"') + C(36, 22, 3, "#000", 'opacity="0.2"')
G["scales"] = P("M30 8 h4 v48 h-4 Z M20 56 h24 v4 h-24 Z M10 14 h44 v4 h-44 Z") + S("M12 18 L4 36 M12 18 L20 36 M52 18 L44 36 M52 18 L60 36", 2) + P("M2 36 h20 C20 44 4 44 2 36 Z M42 36 h20 C60 44 44 44 42 36 Z") + C(32, 8, 4)
G["trap"] = S("M6 36 C6 52 58 52 58 36", 5) + S("M6 28 C6 12 58 12 58 28", 5) + P("M12 36 l4 -8 l4 8 l4 -8 l4 8 l4 -8 l4 8 l4 -8 l4 8 l4 -8 l4 8 Z")
G["heart"] = P("M32 58 C14 44 4 34 4 22 C4 12 12 6 20 6 C26 6 30 10 32 14 C34 10 38 6 44 6 C52 6 60 12 60 22 C60 34 50 44 32 58 Z")
G["music"] = P("M22 14 L54 6 V44 C54 50 48 54 42 54 C36 54 34 50 34 46 C34 42 38 38 44 38 C46 38 48 38 50 40 V16 L26 22 V50 C26 56 20 60 14 60 C8 60 6 56 6 52 C6 48 10 44 16 44 C18 44 20 44 22 46 Z")
G["bubble"] = ring(26, 36, 18, 4) + ring(48, 16, 9, 3) + ring(52, 44, 6, 3) + P("M16 30 C18 24 22 22 26 22", "none", f'stroke="{W}" stroke-width="3" stroke-linecap="round"')
G["star"] = P("M32 2 L38 26 L62 32 L38 38 L32 62 L26 38 L2 32 L26 26 Z") + C(50, 12, 3) + C(14, 50, 2.5)
G["moon"] = P("M40 4 C24 6 12 18 12 34 C12 50 26 62 42 60 C30 56 22 46 22 32 C22 18 30 8 40 4 Z")
G["void"] = S("M32 32 m0 -3 a3 3 0 1 1 -3 3 a7 7 0 0 1 7 -7 a11 11 0 0 1 11 11 a15 15 0 0 1 -15 15 a19 19 0 0 1 -19 -19 a23 23 0 0 1 23 -23", 4)
G["paw"] = f'<ellipse cx="32" cy="44" rx="14" ry="12" fill="{W}"/>' + C(14, 28, 6) + C(25, 16, 6) + C(39, 16, 6) + C(50, 28, 6)
G["hood"] = P("M32 4 C16 4 8 20 8 36 C8 46 10 54 6 60 H58 C54 54 56 46 56 36 C56 20 48 4 32 4 Z") + P("M32 18 C22 18 18 28 18 36 C18 44 24 50 32 50 C40 50 46 44 46 36 C46 28 42 18 32 18 Z", "#000", 'opacity="0.75"') + C(26, 36, 2.5, W) + C(38, 36, 2.5, W)
G["feather"] = P("M54 4 C30 8 14 24 12 50 L8 60 L12 58 L16 50 C40 48 54 30 54 4 Z") + S("M50 10 L14 54", 2, 'stroke="#000" stroke-opacity="0.35"')
G["temple"] = P("M32 4 L60 20 H4 Z") + P("M8 22 h48 v4 h-48 Z M10 28 h6 v24 h-6 Z M22 28 h6 v24 h-6 Z M36 28 h6 v24 h-6 Z M48 28 h6 v24 h-6 Z M6 54 h52 v6 h-52 Z")
G["anvil"] = P("M6 16 H48 C54 16 58 20 60 26 C52 26 48 28 46 32 H40 V40 H48 V48 H16 V40 H24 V32 C18 30 10 26 6 22 Z") + P("M12 52 h40 v6 h-40 Z")
G["fist"] = P("M16 26 C16 22 20 20 24 20 V14 C24 10 28 8 31 10 C33 7 38 7 40 11 C43 9 47 11 47 15 C50 14 54 16 54 20 V40 C54 50 48 58 38 58 H28 C20 58 14 52 14 44 V32 C14 28 16 26 16 26 Z") + S("M24 20 V30 M32 12 V28 M40 13 V28 M47 16 V28", 2, 'stroke="#000" stroke-opacity="0.3"')

ART_MAP = {
 "sword":"sword","dagger":"dagger","spear":"spear","shield":"shield","tower":"tower","bow":"bow","arrow":"arrow","volley":"volley",
 "target":"target","staff":"staff","orb":"orb","gem":"gem","mirror":"mirror","flame":"flame","frost":"frost","lightning":"lightning",
 "skull":"skull","potion":"potion","flask":"flask","cauldron":"cauldron","leaf":"leaf","tree":"tree","wolf":"wolf","bird":"bird",
 "spider":"spider","dragon":"dragon","bat":"bat","turtle":"turtle","horse":"horseshoe","helmet":"helmet","crown":"crown","book":"book",
 "scroll":"scroll","mask":"mask","gear":"gear","club":"club","axe":"axe","wing":"wing","halo":"halo","sun":"sun","candle":"candle",
 "drop":"drop","demon":"demon","banner":"banner","horn":"horn","slime":"slime","scales":"scales","trap":"trap","fist":"fist",
 "bubble":"bubble","feather":"feather","temple":"temple","anvil":"anvil","hood":"hood","paw":"paw","void":"void",
 "quiver":"bow","dna":"potion","rune":"star","leech":"drop","titan":"helmet","troll":"club","pillar":"temple","well":"drop",
 "beacon":"sun","smite":"lightning","nova":"star","dove":"bird","priestess":"halo","pilgrim":"staff","ward":"shield","wall":"tower",
 "pact":"scroll","siphon":"drop","shadowbolt":"void","hellfire":"flame","ritual":"candle","soul":"moon","imp":"demon","fiend":"demon",
 "hound":"wolf","homunculus":"slime","chimera":"dragon","mercury":"drop","alembic":"flask","polymorph":"void","meteor":"flame",
 "missiles":"star","spark":"star","phoenix":"bird","wyrm":"dragon","wyvern":"dragon","gryphon":"bird","goblin":"mask","sling":"target",
 "lute":"music","spring":"drop","knight":"helmet","golem":"gear","flag":"banner","shockwave":"lightning","wisp":"star","catapult":"gear",
 "turtle":"turtle","hands":"heart","heart":"heart","shockwave":"lightning",
}

CLASS_ICONS = {
 "class_archer": G["bow"],
 "class_mage": S("M18 60 L36 26", 6) + C(40, 18, 12) + P("M40 4 L43 15 L54 18 L43 21 L40 32 L37 21 L26 18 L37 15 Z", "#000", 'opacity="0.35"') + C(12, 14, 3) + C(56, 40, 3) + C(54, 6, 2),
 "class_warrior": f'<g transform="translate(6 6) scale(0.82)">{G["shield"]}</g>' + f'<g transform="translate(4 4) scale(0.875)">' + rot(P("M27 2 L37 2 L37 38 L32 44 L27 38 Z", "#2a2438") + P("M16 38 h32 v6 h-32 Z", "#2a2438") + P("M28.5 44 h7 v12 h-7 Z", "#2a2438") + C(32, 59, 4.5, "#2a2438"), 45) + '</g>',
 "class_cleric": G["sun"],
 "class_warlock": G["demon"],
 "class_alchemist": G["flask"],
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, body in G.items():
        open(os.path.join(OUT, f"g_{name}.svg"), "w").write(svg(body))
    for name, body in CLASS_ICONS.items():
        open(os.path.join(OUT, f"{name}.svg"), "w").write(svg(body))
    # Application icon: crossed sword & staff on a shield badge.
    app = (f'<rect x="2" y="2" width="60" height="60" rx="12" fill="#1d1a2e" stroke="#d9b45a" stroke-width="3"/>'
           f'<g transform="translate(8 8) scale(0.75)">{G["shield"].replace(W, "#d9b45a")}</g>'
           f'<g transform="translate(14 14) scale(0.56)">{G["sword"].replace(W, "#fff3d6")}</g>')
    open(os.path.join(OUT, "app_icon.svg"), "w").write(svg(app))
    art_dir = os.path.join(os.path.dirname(__file__), "..", "data")
    json.dump(ART_MAP, open(os.path.join(art_dir, "art_map.json"), "w"), indent=1, sort_keys=True)
    print(len(G), "glyphs written")
