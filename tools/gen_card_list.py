#!/usr/bin/env python3
"""Regenerates docs/CARDS.md from the JSON card database. Run from the project root."""
import json, os
ROOT = os.path.join(os.path.dirname(__file__), "..")
classes = json.load(open(os.path.join(ROOT, "data/classes.json")))
order = [("standard", "Core general cards (in every normal deck)"), ("general", "Expansion general cards (custom decks only)"), ("archer", "Archer"), ("mage", "Arcanist"), ("warrior", "Vanguard"),
         ("cleric", "Cleric"), ("warlock", "Occultist"), ("alchemist", "Alchemist"), ("tokens", "Tokens (created by effects, not in decks)")]
out = ["# CLASS WARS — Card List", "", "Generated from `data/cards/*.json` by `tools/gen_card_list.py`. 130 general cards (30 core + 100 expansion), 120 class cards, plus tokens.", ""]
for fname, title in order:
    cards = json.load(open(os.path.join(ROOT, f"data/cards/{fname}.json")))
    out.append(f"## {title} ({len(cards)})")
    if fname in classes:
        a = classes[fname]["ability"]
        cost = f"{a['mana_cost']} mana" + (f" + {a['hp_cost']} HP" if a["hp_cost"] else "")
        out.append(f"*Ability — **{a['name']}** ({cost}): {a['description']}*")
    out.append("")
    out.append("| ID | Name | Type | Cost | Atk | HP | Rarity | Text |")
    out.append("|---|---|---|---|---|---|---|---|")
    for c in sorted(cards, key=lambda c: (c["cost"], c["id"])):
        atk = c.get("attack", "") if c["type"] == "creature" else "–"
        hp = c.get("hp", "") if c["type"] == "creature" else "–"
        out.append(f"| {c['id']} | {c['name']} | {c['type'].capitalize()} | {c['cost']} | {atk} | {hp} | {c['rarity'].capitalize()} | {c['description']} |")
    out.append("")
open(os.path.join(ROOT, "docs/CARDS.md"), "w").write("\n".join(out))
print("docs/CARDS.md written")
