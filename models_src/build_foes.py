#!/usr/bin/env python3
"""Builds the enemy armies. Each has its own file and its own picture, so a level only loads the soldiers it has.
    python3 models_src/build_foes.py tonkinese          the Royalists -> game/models/parts/foes_tonkinese.glb, _skin, _bump, _dye
    python3 models_src/build_foes.py ""                 the file the other armies still share -> game/models/parts/foes.glb ...
    ONLY=toad,bark_warty python3 models_src/build_foes.py wilden    just those pieces, for a quick look (then build it whole)"""
from foekit import *
import foes, creatures, kingdoms, citizens
from foes import MAKE, PLANT, Now
KIT = "glasses tophat crystals flasks cape medals goggles greatcoat arm_sleeve".split()
ARMIES = {
    # the armies that still share the first file, in their first looks, until each gets its own
    "": "lynx boar lizard bear stag bark bark_scaly arm_bark arm_scaly leg_fur leg_scaly hood thorns fangs club sickle flask shield_bark tail_brush tail_thin".split() + KIT,
    # every Tonkinese soldier until the king died: the Royalists, in red and gold
    "tonkinese": "tiger buffalo crane jackal boar turtle crab royal arm_royal arm_pincer leg_royal cap_royal tophat_royal horn_gold carapace crown bandage pack radio baton sword mace flask "
                 "shield_riot tail_cat tail_tuft tail_snap tail_brush".split() + KIT,
    # the tropical kingdom of tin
    "tinselnee": "leopard sunbear pangolin hornbill lizard tapir tin arm_bare arm_bare_scale arm_bare_plume leg_tin terendak headcloth kris mace flask shield_tin scale_mantle tail_scaled tail_cat tail_thin bandage pack".split() + KIT,
    # winter warriors, and the modern clothes they hide in
    "sary": "wolf walrus muskox owl lynx ram parka ruff arm_parka arm_curse leg_bound hood_fur iceaxe sword flask shield_steel tail_brush hoodie arm_hoodie arm_hidden leg_jeans bandage".split() + KIT,
    # the living wood
    "wilden": "stag badger hare toad beetle bark bark_warty bark_chitin arm_bark arm_warty arm_chitin leg_fur leg_hoof leg_warty leg_chitin hood thorns fungus elytra club sickle flask shield_bark tail_bob tail_brush".split() + KIT,
    # what hunts at night
    "beast": "bear hyena vulture bat rat brute brute_plume arm_brute arm_plume leg_brute leg_talon thorns fangs bones chains club cleaver flask shield_bark wings batwings tail_brush tail_rat tail_bob".split() + KIT,
    # the people of Hallow Harbour: those with names, and everybody else
    "harbour_named": "marrow wren stoneox moth peacoat jumper_bird raincoat workvest mothdress wings mane apron arm_wing arm_moth arm_hoodie arm_sleeve leg_bird leg_moth leg_boot tail_fan tail_tuft sailor hardhat".split(),
    "harbour_crowd": "newt toadcap seedlion mole spiral hare fernfox inkcrow owl ram jumper jumper_bird raincoat hoodie scarf four panniers scarf_four arm_wing arm_hoodie leg_bird leg_paw leg_newt leg_jeans tail_fan tail_fern tail_newt tail_bob tail_tuft".split(),
}
ONLY = [x for x in os.environ.get("ONLY", "").split(",") if x]
def build(army):
    Now.army = T = Army(army if army.startswith("harbour") else "foes_" + army if army else "foes"); PLANT.clear()
    for id in ARMIES[army]:
        if not ONLY or id in ONLY: MAKE[id]()
    T.slim(); T.paint(); N1 = ((.10, .10, .10), (.60, .60, .60), (1., 1., 1.))
    T.bunches(0, [N1], length=(60, 100), width=(2.6, 3.9), curl=.08); T.bunches(1, [N1], length=(54, 92), width=(2.6, 3.9), curl=.08, seed=8)
    CELLS = [[(4 + i * 120, FULL + 6 + s * 124) for i in range(17)] for s in (0, 1)]
    for part, key, n, size, slot, flow, where, seed, flat_, *crown in PLANT:
        if part not in T.at: continue
        T.plant(part, key, n, size, CELLS[slot], flow, where, seed=seed, flat=flat_ * .62, aspect=.50)
        if crown: T.tufts[-1] = (part + "_crown",) + T.tufts[-1][1:]
    T.write(); print("%s: %d pieces, %.0f dots to a unit" % (army, len(T.at), T.lo))
if __name__ == "__main__":
    for a in sys.argv[1:] or ["", "tonkinese", "tinselnee", "sary"]: build(a)  # the others are still waiting for their pieces
