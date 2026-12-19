#!/usr/bin/env python3
"""Builds the free version's fixed decks (data/preset_decks.json).

Every class gets two 50-card decks: an Offensive one and a Defensive one. Both hold all 20 class cards once,
plus 30 different general cards (standard + expansion, one copy each) chosen by a style score and a mana curve.
Run from the project root: python3 tools/gen_preset_decks.py
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ["archer", "mage", "warrior", "cleric", "warlock", "alchemist"]
# How many general cards of each cost band (1-2, 3-4, 5-6, 7+) a style wants: 30 in total.
CURVE = {"offensive": [7, 12, 8, 3], "defensive": [7, 11, 8, 4]}


def load(name):
    with open(os.path.join(ROOT, "data", "cards", name + ".json")) as f:
        return json.load(f)


def band(cost):
    return 0 if cost <= 2 else 1 if cost <= 4 else 2 if cost <= 6 else 3


def effect_words(card):
    out = []
    for e in card.get("effects", []):
        out.append((e.get("trigger", ""), e.get("action", ""), e.get("target", ""), e.get("amount", 0) or 0))
    return out


def score(card, style):
    cost = max(card["cost"], 1)
    kw = set(card.get("keywords", []))
    atk, hp = card.get("attack") or 0, card.get("hp") or 0
    s = 0.0
    if card["type"] == "creature":
        s += ((atk * 1.2 + hp * 0.8) if style == "offensive" else (atk * 0.6 + hp * 1.4)) / cost
    off = {"charge": 1.6, "windfury": 1.4, "marksman": 1.3, "venom": 0.8, "lifesteal": 0.3, "guard": -0.4, "barrier": 0.3, "elusive": 0.6}
    dfn = {"guard": 1.6, "barrier": 1.1, "lifesteal": 1.2, "venom": 0.7, "elusive": 0.4, "charge": -0.2, "windfury": 0.0, "marksman": -0.3}
    table = off if style == "offensive" else dfn
    for k in kw:
        s += table.get(k, 0)
    for trig, act, tgt, amt in effect_words(card):
        amt = amt if isinstance(amt, (int, float)) else 2
        if style == "offensive":
            if act == "damage" and tgt in ("enemy_bearer", "all_enemies", "random_enemy"):
                s += 0.5 + amt * 0.35
            elif act == "damage":
                s += 0.7 + amt * 0.3
            elif act == "buff" or act == "add_keyword":
                s += 0.6
            elif act in ("draw", "gain_mana"):
                s += 0.4
            elif act in ("heal", "shield"):
                s -= 0.3
        else:
            if act in ("heal", "shield"):
                s += 0.5 + amt * 0.25
            elif act == "destroy" or act == "stun" or act == "silence" or act == "take_control":
                s += 1.0
            elif act == "damage" and tgt in ("all_enemy_creatures", "all_creatures", "all_other_creatures"):
                s += 0.9 + amt * 0.2
            elif act == "damage":
                s += 0.4 + amt * 0.15
            elif act == "summon":
                s += 0.6
            elif act == "draw":
                s += 0.5
            elif act == "buff":
                s += 0.4
    if style == "offensive" and cost <= 3:
        s += 0.4
    return s


def build(general, style):
    ranked = sorted(general, key=lambda c: (-score(c, style), c["id"]))
    want = CURVE[style][:]
    picked = []
    for c in ranked:
        b = band(c["cost"])
        if want[b] > 0:
            picked.append(c["id"])
            want[b] -= 1
    # Fill any band that ran out of candidates with the best remaining cards.
    for c in ranked:
        if len(picked) >= 30:
            break
        if c["id"] not in picked:
            picked.append(c["id"])
    return sorted(picked[:30])


def main():
    general = [c for c in load("standard") + load("general") if c.get("rarity") != "token" and not c["id"].startswith("TKN")]
    decks = {}
    for cl in CLASSES:
        cls_cards = sorted(c["id"] for c in load(cl))
        assert len(cls_cards) == 20, cl
        decks[cl] = {
            "offensive": {"name": "Offensive deck", "cards": build(general, "offensive") + cls_cards},
            "defensive": {"name": "Defensive deck", "cards": build(general, "defensive") + cls_cards},
        }
    with open(os.path.join(ROOT, "data", "preset_decks.json"), "w") as f:
        json.dump(decks, f, indent=1)
    names = {c["id"]: c for c in general}
    for style in ("offensive", "defensive"):
        ids = decks["archer"][style]["cards"][:30]
        print(style, "avg cost %.2f" % (sum(names[i]["cost"] for i in ids) / 30))
        print("  " + ", ".join(f'{names[i]["name"]}({names[i]["cost"]})' for i in ids))


if __name__ == "__main__":
    main()
