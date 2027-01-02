# Design decisions

What was decided, when and why, newest first.

- **This file** records choices and their reasons.
- **[DESIGN.md](DESIGN.md)** says how the game works, and [TECH.md](TECH.md) how it is built.
- **[Issues](https://github.com/ergooding/quadrillions/issues)** hold what is still open: ideas, questions and work in progress (labeled `in progress`).

Add an entry when a choice is made. If a later choice replaces it, add a new entry and note that on the old one, rather than rewriting it. Entries are Evan's decisions, or suggestions Evan agreed to. Details Claude picked that Evan hasn't confirmed are marked **Unconfirmed**.

## 2027-01-02

### The Town Hall and Markets bring in 50% more money
This takes back part of the cut in "Everybody who fights has a size, measured in Gun Towers", and replaces the amounts in "Markets can be upgraded to bring in more".
- **Decided by Evan:** both bring in 50% more.
- **Result:** in `main` ([#118](https://github.com/ergooding/quadrillions/issues/118)). Money a minute, before bonuses: the Town Hall 144, 216 and 360 at its three levels, the Governor's Palace 270, the Citadel 216, and the first Market 54, 81 and 108 at its three levels.
- **Unconfirmed:** that all levels and both other ways to level 3 rise by the same half. That costs, the steps between the levels of a Market and the fifth less for every further one stay. That the handbook says what they bring in a minute, not in each payment, which can be a fraction now.

### A campaign is easy, normal or hard
- **Decided by Evan:** a campaign gets simple difficulty settings. The waves as they are now are "hard", with "normal" and "easy" as two steps down. "the lever we should use is entirely quantity-based".
- **Result:** in `main`. Picked in the New campaign window, as a file in `resources/difficulties/`.
- **Unconfirmed:**
  - Normal has 70% of the locals of Hard, and Easy 45%.
  - It counts for waves, uprisings, groups out in the world and the guards of settlements. The number of settlements, the time between waves, prices and what each local can do stay the same. So do the rules for loot, by which a smaller wave gives a little more per local.
  - Waves get smaller as on a less dangerous world: fewer of everybody, but a kind that comes at all still comes with at least one. So the first war machine and a lone giant are there on Easy too.
  - Normal is picked at first. Whoever starts over gets the one they had.
  - It can't be changed during a campaign. Campaigns from before are on Hard, which is what they were.
  - Single runs of Waves and Exploration have no choice and stay as they were.

### Every wave comes with "HOSTILES INCOMING"
This replaces "once in a run" in "The first wave comes with "HOSTILES INCOMING"" and "A warning when the first wave starts".
- **Decided by Evan:** each wave gets the alert, not only the first.
- **Result:** in `main`. It looks and flashes as before.
- **Unconfirmed:** that the final assault and the waves of the tutorial have it too. That it starts over when a wave is called while it still shows.

## 2027-01-01

### More money and less organic material from kills
- **Decided by Evan:** after playing, the cut in "Kills give less, most of all in huge waves" was a little too aggressive on money, and not enough on organic material. The other values feel good.
- **Result:** in `main` ([#117](https://github.com/ergooding/quadrillions/issues/117)).
- **Unconfirmed:** the numbers: natives give all their money up to waves of 8 Gun Towers, and all their organic material up to 2 (both were 4). So large waves give about two thirds more money and two fifths less organic material than before. Stone and timber stay, and so does all loot outside of waves.

### The Pilgrim's Waystation needs Town Hall II
- **Decided by Evan:** "pilgrim's waystation should require town hall level 2".
- **Result:** in `main`. Until then, a base stays within the 28 cells around the Town Hall. Waystations that already stand in a saved game stay and keep working.

### Towers are weaker than walls, each by its role
This replaces "Towers are as strong as walls" in "Towers can be parts of walls, like turrets". Towers still go on walls.
- **Decided by Evan:** "towers should have lower health than walls to incentivize protecting them. they should also have health aligned with their role and the position that role lends to".
- **Result:** in `main` ([#115](https://github.com/ergooding/quadrillions/issues/115)).
- **Unconfirmed:**
  - The numbers, where a wall has 4,000: Scatter Tower 3,000, because it has to stand right at the gap. Gun Tower 2,000, because it reaches 8 cells and can stand a little behind. Gazer 1,600, because it covers the way from the side and something should stand beside it. Mortar 1,000, because it can't hit what is close and belongs behind everything.
  - A tower in a wall keeps its own health, so it is the weak point of a closed base. As before, locals leave it alone as long as there is another way that is wide enough, except for those who shoot at buildings on their way.
  - Dressed Stone, Buttresses and Steel Core strengthen towers and walls alike, so no tower gets ahead of a wall with the same research.
  - A tower that is put on a damaged wall starts with the same share of its health, and the wall gets that share back when the tower comes off.
  - "How long a group takes to bring down a tower", by which the damage of everybody is set, now means a wall. So nobody's damage changed, and towers fall faster.
  - Measured in a scripted lane with 20 towers without upgrades, before and now. Closed at both ends: the seventh wave got through after 60 to 65 seconds, now 27 to 28, with a Mortar in the wall as the first to fall. The fourth wave didn't get through in 130 seconds, now after 36. Open: about as many got through, but 8 towers fell to the seventh wave, where it was none.

### Towers can miss
This changes "Towers get the roles Evan gave them" in how well each of them hits.
- **Decided by Evan:** all towers need miss chances, nothing fancy, tied to the damage falloff if that takes little effort. The Gun Tower and the Scatter Tower miss very rarely overall. The Gun Tower is "accurate over a long range with little accuracy falloff". The Scatter Tower is "incredibly accurate in its close range circle but the accuracy should fall off dramatically". The Mortar is "wildly inaccurate all the time". The Gazer is "relatively inaccurate with a small distance falloff". If it is trivial, there is a chance to hit everything in the area of the target.
- **Result:** in `main` ([#114](https://github.com/ergooding/quadrillions/issues/114)). `accuracy`, `far_accuracy` and `strays` in the combat tables. The chance falls off over the same ground as the damage.
- **Unconfirmed:**
  - The numbers, up close and at the end of the range: Gun Tower 97% and 92%, Scatter Tower 98% and 40%, Gazer 75% and 65%. A Mortar's shell lands anywhere within 2.5 cells of its target, which leaves about 60% of its damage against a small single one.
  - The Scatter Tower keeps half of its damage at the end of its range (was a fifth), so that damage and accuracy together come to the same fifth.
  - The Scatter Tower has its chance for everybody in the blast. A miss of a Gun Tower or Gazer hits somebody else within a cell of the target, if anybody is there.
  - Buildings of the locals are only missed by Mortars. Walking buildings, the Citadel, units and locals don't miss.
  - Measured in the scripted lane of #104 with a mixed wave of 300, how many got through before and now, without upgrades: 14 mixed towers 140 and 150 (two runs each), 22 Gun Towers 210 and 223, 19 Scatter Towers 261 and 264, 8 Gazers 89 and 92, 6 Mortars 165 and 184. With everything at level III: 14 mixed towers 2 and 8. Against a single tough local, Mortars do about half to two thirds of the damage they did, and Gazers about two thirds.

### A base uses at most two elements, by the level of the Town Hall
This adds a limit to "Towers and spikes can be imbued with elements".
- **Decided by Evan:** "only be allowed two elemental damage types at a time, with them being gated by town hall levels". Level 2 allows one, and any level 3 allows two.
- **Result:** in `main` ([#112](https://github.com/ergooding/quadrillions/issues/112)). At the first level there are none.
- **Unconfirmed:**
  - The limit is for all towers together, and each still has one element. What towers have or are getting counts, not what is researched.
  - Spikes on walls don't count, because they come from doctrines.
  - Whoever has more than there is room for, in an old save or after losing the Town Hall, keeps it. Only another kind is refused.
  - Several selected towers can change together when there is only room once the last of them has changed, but only if all can be paid.
  - A button "No element" (N) takes the element out of a tower. It is pressed twice, and nothing is given back.
  - Doctrines that need two elements are still offered as before, and now say what they need.

### Intelligence limits the towers, and Habitats feed fewer units
- **Decided by Evan:** Intelligence is a finite resource that drives how many towers the player can have, and for now a second thing that Habitats provide. Habitats provide significantly fewer supplies.
- **Why:** it was very cheap to create a huge army after a couple of waves.
- **Result:** in `main`. It replaces Brain Vats as the source for now ([#65](https://github.com/ergooding/quadrillions/issues/65)). The Town Hall provides enough for six towers, as Evan asked there.
- **Unconfirmed:** the numbers: 3 Intelligence and 3 supplies per Habitat (was 8 supplies). By Evan's recorded runs, 22 towers stood at wave 3 and 44 at wave 10, with up to 13 Habitats, which now allow 45. A wave of the strength of 20 Gun Towers, about the sixth, takes 5 Habitats. That every tower takes up one, whatever its kind, upgrades none, and walking buildings none. That more levels of the Town Hall add none. That towers stay when it falls short, and do less damage in proportion. That the tutorial asks for two Habitats at first, and 8 Marksmen instead of 12.

### Killed locals don't raise the supplies any more
- **Decided by Evan:** only buildings give supplies. This changes "There are five resources, and enemies can drop all of them".
- **Why:** kills raised the limit for good. In one run Habitats gave 72 of 516 supplies, and nearly all the rest came from kills.
- **Result:** in `main`. Foot soldiers, medics and war machines give one of their other resources instead.

### Kills give less, most of all in huge waves
- **Decided by Evan:** rein in what kills give in general, because once waves become huge it is hard to spend it all.
- **Result:** in `main`.
- **Unconfirmed:** how: waves stronger than 4 Gun Towers give less per native, so that ten times the strength gives about twice as much. By a script, the eighth wave of a Purge gives about 1,900 resources instead of 9,500, and the tenth about 1,500 instead of 12,600. Foot soldiers give 3 organic material and 2 of something else (were 5 and 3). That those outside of waves give as much as before, so that going out pays. That what doctrines add isn't cut.

### The first wave comes with "HOSTILES INCOMING"
This replaces the words in "A warning when the first wave starts".
- **Decided by Evan:** the words, in a font that fits the style of the game. Of three mock-ups, "closer to B but more like the opening title and without a background". B was a hazard sign with heavy red letters. "It must be impacted by the vhs effect".
- **Result:** in `main` ([#111](https://github.com/ergooding/quadrillions/issues/111)). The letters are those of the title in the main menu, just as large, in red with a dark edge, and they are on the drone feed like it.
- **Unconfirmed:** that F3 turns the effect off there too, like for the title. That it still comes only once in a run (**replaced** by "Every wave comes with "HOSTILES INCOMING""), flashes as before, and is a little further down.

### Giants pass each other on the way, and only go where they can drive
This changes "Giants are hard barriers for each other", which made groups hold themselves up.
- **Decided by Evan:** "the wheeled units seem to end up blocking their own way more than successfully moving". Evan agreed to let giants overlap briefly while driving, but not while fighting, holding or dug in, and to send units only where they can drive.
- **Result:** in `main` ([#110](https://github.com/ergooding/quadrillions/issues/110)). Giants on their way get through each other and through parked ones. Near an enemy, while one strikes, holds its position or is dug in, they are barriers as before. An Impaler gets no place in mire.
- **Unconfirmed:**
  - They spread out to the sides while they drive, where there is room.
  - It counts as a fight from six cells before the enemy, and for shooters as soon as they can hit it. Those who are still inside each other then move apart, mostly within a second.
  - A parked giant doesn't keep others out of a gap. One that holds its position does.
  - Giants no longer trade places, because nobody closes off the others any more.

### Infrastructure costs more money too
This changes "Infrastructure costs more, and every shipping mission asks for more", where the money stayed as it was.
- **Decided by Evan:** the money that orbital infrastructure costs goes up as well.
- **Result:** in `main`. An Orbital Dock costs 600 money (was 150), a Gene Archive 800 (was 200), a Garrison 500 (was 100) and a Refinery 300 (was 100). The other resources they cost stay.
- **Unconfirmed:** all of these numbers. A mission pays 150 to 250 money, and a held world brings in at most 60 per cycle, so most pieces take money that was sent up with a Launch Pad, or several expeditions. The Refinery stays the cheapest, because it only doubles what one world brings in.

### Walls can be lowered and raised with all adjacent ones
- **Decided by Evan:** a "Lower All Adjacent" button for raised walls, and "Raise All Adjacent".
- **Result:** in `main`, beside Lower and Raise. It adds to "Walls can be lowered and raised, once that is researched".
- **Unconfirmed:** that adjacent means the whole stretch of joined walls, corners included, not just the direct neighbors. That it stops at gaps, at towers and at walls in the other state. The keys O and E, the icons, and that the tooltip counts the walls.

### A Launch Pad can keep bringing resources down
- **Decided by Evan:** besides "Keep sending to orbit" there is a "Keep bringing down from orbit" ([#108](https://github.com/ergooding/quadrillions/issues/108)).
- **Result:** in `main`, as a fourth page on the Launch Pad. It adds to "Harvest asks for far more, and rockets keep going by themselves", where only sending up could repeat.
- **Unconfirmed:**
  - Both directions share the turns of a pad, and a resource only goes one way on it. Two pads may still carry the same one up and down.
  - It doesn't stop by itself, so it can empty the stockpile that pays for infrastructure and cargo. The tooltip shows how much is left in orbit.
  - What comes down is still taken off what a mission counts, as by hand, or the same stone could count twice. The tooltip says so in red while a mission asks for that resource.
  - The key B, and a fee and a time as by hand.

### There is three times as much music
- **Decided by Evan:** "let's triple the amount of music we have so there's more variation" ([#107](https://github.com/ergooding/quadrillions/issues/107)).
- **Result:** in `main`. Three original pieces for runs instead of one, each with its own calm, watchful and battle, and three for the menu and the campaign map instead of one.
- **Unconfirmed:** the new pieces: "Iron tide" (slow, low brass and machines) and "Thin soil" (fast, picked strings and hand drums) for runs, "Empty channel" (sparse and lonely) and "Lamplight" (warm) for the menu. That they are split evenly between runs and the menu. That which one is heard is left to chance, but never the same twice in a row, and that each is played twice, about three minutes, before the next takes over within 7 seconds. That this waits while there is a battle.

### Units and locals beat each other like rock, paper and scissors
- **Decided by Evan:** towers stay as strong as they are, so that units can be balanced against each other in small numbers. The ideal is "the starcraft 2 rock paper scissors balance with a wide range of engagement durations". The weakest locals felt too tough beside the Warden, and there weren't enough kinds of locals. Evan agreed to the plan and to the table of who should beat whom ([#102](https://github.com/ergooding/quadrillions/issues/102)), and a fight that ends one step off what the table wants is fine.
- **Result:** in `main`. Shock beats shooters, shooters beat the line, and the line beats shock, through bonuses in `resources/combat/`. A script fought every unit against every local of all three civilizations at equal worth, and `matches.csv` has how it ended.
- **Decided by Evan (later that day):** the interface doesn't show who beats whom. So tooltips, the line about a selected local and the handbook say nothing about it.
- **Unconfirmed:** every cell of the table, which role somebody has, and all numbers. That bonuses never count against towers and buildings. That an Impaler loses to foot soldiers, shooters and fire carriers, because one spike kills one of them. What the script couldn't reach: a few fights end two steps off, mostly of the Grinder, the Strider and the Impaler against heavy troops and war machines.

### The Revenant and the Impaler are back
- **Decided by Evan:** both come back, up to the newer standard for looks and sound, and at their place in the tech tree, where nothing may skip a step.
- **Result:** in `main`. Part of [#54](https://github.com/ergooding/quadrillions/issues/54). This changes "Each size of unit needs a new step, and unused units are set aside".
- **Unconfirmed:** that both come from the Factory, so after Town Hall II, the Revenant after Grafting and the Impaler after Ballistics with a Chapel of Trajectories. Their prices and those of their upgrades. Their looks: open ribs around a furnace and a stranger's arm with hooks, and a crossbow on a cart whose winch is somebody's back.

### Raiders, pikemen and giants join the locals
- **Decided by Evan:** three new locals for every civilization: a fast one that hunts shooters, one with something long against what is large, and a giant worth five war machines.
- **Result:** in `main`, in waves and out in the world.
- **Unconfirmed:** who they are: riders on horses and a motorbike, a Long Spear, a Halberdier and a Lance Sapper, the Bronze Colossus, the Procession Giant and the Wrecking Crane. That raiders only hunt out in the world, because a wave never leaves its way. That a giant leads every tenth wave, and lives beside some settlements.

### Strong locals look and hit like it
- **Decided by Evan:** the strongest locals "don't project their strength very well visually". They should strike less often and much harder, throw people, shake the ground, and be larger.
- **Result:** in `main`. Heavy troops and war machines are a fifth to a third larger. Heavy troops, the Covered Ram and giants throw whoever stands in front of them.
- **Decided by Evan (later that day):** the blows of giants shake the view and disturb the picture like explosions do.
- **Unconfirmed:** the sizes, the times between blows, and how far somebody flies. That a giant's blow counts as an explosion that reaches 4.5 cells, and throws up pools too.

### Upgrades of towers ramp less, waves have more in them, and a Purge presses harder
- **Decided by Evan:** upgrades made the damage ramp so fast that nothing seemed to get through. "Enough pressure should bring anything down", later waves may be really punishing, and a Purge should reward going out until turtling is untenable ([#101](https://github.com/ergooding/quadrillions/issues/101)).
- **Result:** in `main`.
- **Unconfirmed:** all numbers. Damage upgrades are 1.25, 1.5 and 1.75 times (were 1.5, 2 and 2.5), speed 1.15, 1.3 and 1.45 (were 1.3, 1.6 and 1.9), at the same prices. Lightning stuns medium armor for half as long and heavy armor for a quarter. Light troops are about a third of the strength of a wave (was half), throwers and heavy troops more, and fire carriers come from the third wave on. In a Purge, waves from the sixth on grow by 15% more each, which adds up on itself and only brings stronger locals, and each destroyed settlement takes three waves of that away.

## 2026-12-31

### The Mortar is sewn together from several skins and spills over its deck
- **Decided by Evan:** the Mortar needs "more flesh tones around the torso". Out of four mockups Evan picked two to be combined: Overgrown, with flesh that has run over the deck, and Patchwork, with skins of different tones stapled together. The toothed opening is "exactly what i was picturing" and stays.
- **Result:** in `main`. Only the looks: numbers, movements and upgrades are as before. The caps of steel where the arms would be, in "The Mortar is a torso that swallows its rounds upwards", are now stumps.
- **Unconfirmed:** the five skins and where each goes. That the neck, the head and the two halves of the jaw are patched too. Two rolls of fat around the hips, ten flaps that hang over the edge of the deck, and the stumps with bone in them. That the hatch stays free and has lips and teeth of its own.

### The Mortar is a torso that swallows its rounds upwards
The third of the older towers to be reworked towards Evan's vision, after the Scatter Tower and the Gun Tower.
- **Decided by Evan:** it is another humanoid, a torso with a head and no arms. It leans forward and back but not to the side, and the base does all the turning. Rounds go into a large opening at the front of the torso, from a feed in the base. The loading must be visible, but where the rounds come from needn't be. The round travels up an artificially elongated neck and out of a mouth whose jaw is split to make room for it. The head is tilted so far back that the eyes look roughly up and behind. Evan is "less picky" about the upgrades.
- **Result:** in `main`. For this tower it replaces what "Upgrades of towers show what they do" and "The Mortar stands above a wall" say about its looks. Damage, range, pace and whom it hits are as before.
- **Unconfirmed:**
  - The design: ribs around the opening that close like teeth, gaps in the neck through which one sees the round, rods that draw the neck out, and steel caps where the arms would be (**replaced** by stumps, see "The Mortar is sewn together from several skins and spills over its deck"). That it is flesh from the start.
  - That the next round waits in the mouth with its nose out, so that the shot comes at once, and loading takes up to 3 seconds of the 3.2 between two shots, less with speed upgrades.
  - That it leans forward for far targets and back for close ones, about 6 degrees each way.
  - Damage: tusks, horns and sinew, and rounds with bands, then spikes, then a glowing core. Speed: a bellows on each shoulder, then a heart. Range: one more piece of neck per level, with an eye on it.
  - That it is taller than before, about twice the height of a wall, and gets taller with range.

### The Scatter Tower is a little better against crowds
- **Decided by Evan:** after playing the new towers, "much more of a challenge, a big improvement", the Scatter Tower should be better against crowds, "but not by much".
- **Result:** in `main` ([#106](https://github.com/ergooding/quadrillions/issues/106)). This replaces the 20% in "Towers get the roles Evan gave them".
- **Unconfirmed:** the number. Its blast loses 15% of its force with everybody it hits (was 20%). In the scripted lane, 19 of them without upgrades hold 960 runners (was 807 in the same test), and as many throwers as before. Of a mixed wave of 400, 13 get through (was 21).

### Giants are hard barriers for each other
Changed by "Giants pass each other on the way, and only go where they can drive": only in a fight, while holding or dug in.
- **Decided by Evan:** "my giants all seem to be able to stand on top of each other without any penalty while they attack. i'd like them to be hard barriers for each other, but not light units".
- **Result:** in `main` ([#103](https://github.com/ergooding/quadrillions/issues/103)). Giants go around those of their kind who fight or stand, and wait behind them if there is no way.
- **Unconfirmed:**
  - Giants are all units wider than a cell, so Lobbers, Menders, Impalers and Martyrs too, not only Behemoths and Striders. Medium units, such as Breakers, still pass them as before, and so do walking buildings.
  - Whoever fights or stands doesn't give way to those who walk. Of two who walk the same way, the one with less left to go goes first.
  - One that arrives and closes off the others of its type trades places with the one waiting behind it. One that can't get any closer stays where it is.
  - Giants who walk can still squeeze into each other for a moment in a crowded gap, or two get past each other head-on in a passage after 5 seconds. Without that, a group froze in front of a gap for good.
- **Consequence:** fewer giants reach a single enemy at a time. Of six Behemoths, about four do.

### Towers get the roles Evan gave them
- **Decided by Evan:** what each tower is for, and that the three that missed it are changed ([issue #104](https://github.com/ergooding/quadrillions/issues/104)):
  - Gun Tower: "Low rate of fire, high damage and penetration. Ideal for single targets with high armor. Penetration makes it suitable for crowds as well, but considerably less effective than the other towers."
  - Mortar: "Devastating on point of impact, quick damage falloff from point of impact, large force impact that knocks smaller units away. Good for crowd control and armor."
  - Gazer: "High rate of fire in a tight cone for setting up area denial on light armor units. Nearly useless on heavy armor outside of elemental applications"
  - Scatter Tower: "Devastating close range against all targets. High damage falloff means placement is important, but it can be used to manage any armor levels."
- **Result:** in `main`. A limit on the Scatter Tower's blast in crowds and more damage up close, a far stronger direct hit for the Mortar, and bullets of the Gun Tower that go through several locals, `goes_through` in the combat tables. The Gazer stays as it is. This replaces the Mortar's 60 damage in "The Mortar disperses crowds more than it kills", its falloff in "A Mortar's shell runs out in a dense crowd" and the Scatter Tower's shares in "Gazers are for light armor, and Scatter Towers break armor up close".
- **Unconfirmed:** all numbers, and what follows from them:
  - Gun Tower: 60 damage every 1.6 seconds (was 30 every 0.8), so its damage per second, by which everybody is measured, is the same. The bullet does half as much to each one behind its target, up to four in all, and never hits whoever stands in front of the target.
  - Mortar: 200 damage (was 60), 15% left at the edge (was 25%), and 45% less for everybody hit before (was 30%). A direct hit kills a light local again. How far it throws is as before.
  - Scatter Tower: within its inner line 4 times its damage to medium (was 1.5) and 5 times to heavy armor (was twice), and 20% less for everybody hit before (was nothing).
  - In a scripted straight lane at about the same price, without upgrades, the largest wave held before and now: 22 Gun Towers 339 and 440 runners, 37 and 44 heavy troops. 19 Scatter Towers over 5,000 and 740 runners, 44 and 88 throwers. 6 Mortars about as many runners, 10 and 29 heavy troops, 0 and 3 war machines.
  - With all upgrades at level III they are stronger than before against armor: 19 Scatter Towers stop 76 war machines (was 16), 6 Mortars 13 (was 6). How steep upgrades are is still open in [#101](https://github.com/ergooding/quadrillions/issues/101).

### Seven size categories, from Tiny to Behemoth
How large bodies should be, beside the sizes that say how strong somebody is.
- **Decided by Evan:** the categories Tiny, Small, Medium, Large, Huge, Gargantuan and Behemoth. That each has a range of sizes, that all units are sorted into them, and that it is written down what is missing. No reason recorded.
- **Result:** in [size categories](docs/SIZE_CATEGORIES.md). Only a document: nothing in the game changed.
- **Unconfirmed:** the ranges: up to 0.75, 1.3, 2, 3, 5 and 8 cells, and Behemoth from there on. That the longest side of the body at rest counts, with what it carries. That the categories are about looks and not strength, although the two line up one to one.

### The Gun Tower is a torso with guns for a head
In the vein of the Gazer. The second of the older towers to be reworked towards Evan's vision.
- **Decided by Evan:** it is a torso whose head is a gun. Each speed upgrade adds one more barrel, all in the same row. They fire one after the other and recoil like those of the Scatter Tower. Damage combines monstrous sinew and horns with more elaborate barrels, and range adds cybernetic arrays of lenses on stalks over the barrels. The torso can turn a little and the rest of the tower follows late, like the eye of the Gazer, and it can point anywhere within 5 degrees. It has arms with fists that clench and punch as it fires.
- **Result:** in `main`. For this tower it replaces what "Upgrades of towers show what they do" says. Only the looks: damage, range, pace and whom it hits are as before.
- **Unconfirmed:**
  - That it begins with one barrel, so there are two, three and four with the upgrades. It had two from the start before.
  - That the 5 degrees are how far the guns turn on the torso by themselves, half of it to each side. Whoever moves within them is followed by the guns alone, and beyond that by the torso. It still fires at one local at a time, on any side.
  - That the torso is at its target at once, and the waist goes along when it would be more than about 50 degrees behind. Up to 24 degrees of that it catches up slowly.
  - That all barrels of a shot share its damage, which lands with the first one, and that there is one bang for all of them, both as at the Scatter Tower.
  - The arms punch by turns, one for each barrel, if they are back by then. With nobody there, the torso looks around and a hand makes a fist now and then.
  - The design: flesh from the start, in a steel harness, with a belt of rounds from a drum on its back. A pair of horns per level: up from the shoulders, forward around them, and high behind the guns. The barrels get a brake with slots, then sinew and fangs, then a glowing crown with horns of its own.
  - Range: a cluster of three lenses, a ring of seven, and a bar of five with antennas. The barrels don't get longer any more.

### Elevators have no greatest height
This replaces "reaches up to two levels" in "Elevators carry units between levels".
- **Decided by Evan:** elevators have no maximum height. No reason recorded.
- **Result:** in `main` ([#100](https://github.com/ergooding/quadrillions/issues/100)). The mast gets as many pieces as the cliff needs.
- **Unconfirmed:** that price and speed stay the same, so four levels take about 7 seconds instead of 3.6 for two. That it still goes to the nearest top, so it stops at a ledge where units can stand, and that at most 3 cells of cliff may lie between it and the top.

### Holes are dark, and nothing shines in them
- **Decided by Evan:** what is meant as a hole must not have highlights. The depth needn't be modeled, but without light, glints and reflections holes no longer look flat. To be done now.
- **Result:** in `main`. Muzzles, doorways, slots, the recesses of windows, mouths, vents, the Grinder's hopper and the gaps between muscles are of `hole` now, on the player's buildings, the nine units in use and the locals. Black that is no hole, such as stripes, cables and tires, still takes the light.
- **Unconfirmed:** which black surfaces count as holes. That pupils and dark visors keep their glint, because they are wet or glass. That the set-aside units get this when they come back (#54).

### A Gazer's stream stays within 5 degrees
- **Decided by Evan:** the eyeball towers could spray too wide, and are limited to a cone of 5 degrees.
- **Result:** in `main`, as `cone` in the combat tables. Before, each volley went at the three closest locals on any side, often in opposite directions.
- **Unconfirmed:**
  - That the 5 degrees are the whole cone, half on each side of the target, and count for each volley. The stream may still swing further during a salvo.
  - That bullets that find nobody else in the cone hit the same local again.
  - That a salvo stays with its target, and then goes on to whoever is closest to where it aims. The target that the player set counts again with the next salvo.
  - In scripted fights four Gazers kill a bit less than before: 9.3 runners a second instead of 10.1, 6.0 soldiers instead of 7.1, and at level III 39 runners instead of 46.

### Terrain slows the player's units half as much
This changes the speeds in "All units wade through shallow water", "Giants wade through shallow water" and "Units have four ways to move".
- **Decided by Evan:** terrain-induced movement penalties are reduced by half. (#99)
- **Result:** in `main`, in `resources/travel/`. Water goes at 80% of the speed (was 60%), mire on foot and ramps on wheels at 75% (were 50%), cliffs at 59% on legs (was 18%) and 65% on long legs (was 30%), and trampling dense forest at 65% (was 30%).
- **Unconfirmed:**
  - That "by half" halves the share of the speed that is lost.
  - That only the player's units get it, which was recommended to Evan. Mire and climbs slow the locals as before, so that the ground still shapes their streams.

### The barrels of the Scatter Tower recoil one by one
- **Decided by Evan:** the barrels recess independently, like a flak gun. This replaces that all of them jump back together, in "The Scatter Tower is a skull with guns in its mouth", which Evan otherwise finds mostly good.
- **Result:** in `main`. With each shot the four go off one after the other, each with its own flash and its part of the pellets. While one comes out, the next jumps in.
- **Unconfirmed:** the order, crosswise, and that they are 17% of the time between two shots apart. That the damage still lands at once with the first barrel, and that the sound is as before.

### The Scatter Tower is a skull with guns in its mouth
In the vein of the Gazer. The first of the older towers to be reworked towards Evan's vision.
- **Decided by Evan:** its top is a monstrous skull without a lower jaw, with its mouth open. The guns lie mostly inside the mouth, jump back all the way into it with every shot, and come out again before the next one. Damage adds meat and horns around the skull, speed adds autoloaders that one can see, and range still adds eyes on stalks.
- **Result:** in `main`. For this tower it replaces what "Upgrades of towers show what they do" says about damage and speed: the mouth, the throats, the pumps with hands and the heart are gone. Only the looks: damage, range and pace are as before.
- **Unconfirmed:**
  - The design: the skull is thrown back by 30 degrees, clamped to steel where its jaw would hang, with four guns, two fangs, a small socket beside each eye, and a lens in one eye.
  - That it is bone from the start, while other buildings only get bone with upgrades.
  - Damage: a pair of horns per level (up, curled around the cheeks, and on top of the head, with one more on the nose), and more muscle each time. The guns get a thicker mouth with the first level.
  - Speed: one autoloader per level, right, left and behind. A drum of shells turns, and an arm throws a shell into the skull while the guns are inside.
  - Range: the first eye grows out of the empty socket. The guns don't get longer any more, or they wouldn't fit into the mouth.
  - Fire still burns at the corners of the mouth.

### Gazers are for light armor, and Scatter Towers break armor up close
(The Scatter Tower's numbers were **replaced** later that day, see "Towers get the roles Evan gave them".)

- **Decided by Evan:** the Gazer does less damage to medium armor and above. The Scatter Tower does more, but only to those within its close range. Evan had it built with the numbers of [issue #98](https://github.com/ergooding/quadrillions/issues/98): the Gazer does 20% of its damage to medium and 10% to heavy armor (was 40% and 25%), and the Scatter Tower 1.5 times and twice its damage to them within the inner line on the ground, 2 cells without upgrades. All of it before the armor takes off its share.
- **Result:** in `main`. `near_to_medium` and `near_to_heavy` in the combat tables, which any attack with a `full_range` can have. This replaces those shares in "The Gazer, an eyeball with miniguns in its pupil".
- **Unconfirmed:**
  - That "more" is about medium and heavy armor, and light armor takes the same as before.
  - That it stops at the line instead of fading out. Everybody in the splash is measured by their own distance from the tower.
  - In scripted fights at the same price, all upgrades at level III, kills a second before and now: 10 Scatter Towers against throwers 3.7 and 5.1, against Knights 2.0 and 2.6. 4 Gazers against them 2.7 and 1.3, and 1.2 and 0.3. 11 Gun Towers make 3.3 and 1.8.

### The tutorial teaches upgrades
- **Decided by Evan:** the tutorial gets a short lesson about upgrading a Gun Tower, because it never mentioned upgrades.
- **Result:** in `main`, as two lessons, since tower upgrades have to be researched first: Heavy Loads at the Chapel of Trajectories, and then Damage at a Gun Tower.
- **Unconfirmed:** that they come after the Chapel and not right after the first wave, because the research is done there. The texts. That any upgrade of a Gun Tower counts, and that the Town Hall, the Stone Cutter and the Forestry Station are only mentioned.

### Light units stream past the feet of larger ones
This adds to "one light unit per spot": whoever finds no room at an enemy no longer always waits.
- **Decided by Evan:** "light units need to be able to swarm past the feet of larger units. it's important to keep the ability for us to stream light units through cracks in the defense that the larger units create by absorbing focus fire".
- **Result:** in `main`. On a Move they already ran past without delay. Now they do on an attack-move too.
- **Unconfirmed:**
  - On an attack-move or patrol, light units fight an enemy that a larger one holds as long as there is room at it. The rest run on to where they were sent, and don't turn back for those behind them until they are there. Without larger units they wait for room, as before.
  - Larger means that a unit closes the way or has more than light armor.
  - Locals who shoot at a larger unit stay on it while they can reach it, even if a light one comes closer. Those who aren't shooting at one yet still take the nearest.
  - In passages up to two cells wide the order of the group stays, so light ones don't run past there if they go in the same group.

### Doctrines can be turned on and off in debug mode
- **Decided by Evan:** debug mode gets the ability to enable and disable doctrines. Evan picked a Doctrines button that opens a list of all of them with a switch each, and "All off", working while a run goes on.
- **Result:** in `main` ([#97](https://github.com/ergooding/quadrillions/issues/97)).
- **Unconfirmed:** that time stands still while the list is open; that all are off at first; that a saved run keeps them; that the small modifiers aren't in the list.

### Doctrines that make two elements react
- **Decided by Evan:** some doctrines are elemental synergies that the player can unlock, "like stunning a burning unit using electricity causes it to explode". Evan picked all four of [issue #95](https://github.com/ergooding/quadrillions/issues/95): burning and stunned by lightning explodes, poisoned and set on fire bursts into a cloud, a bolt goes on through the slowed, and the slowed shatter when an explosion kills them.
- **Result:** in `main`, as Spark and Tallow, Foul Incense, The Long Handshake and Breaking Bread.
- **Unconfirmed:**
  - The names and texts, and that they are offered like every other doctrine, by chance after a captured world, whether or not the player uses those elements.
  - The numbers: 60 damage within 1.6 cells, 8 health a second for 4 seconds within 2 cells, 6 more jumps, 25 damage within 1.5 cells.
  - That an explosion uses up the fire and sets nobody else alight, and a cloud uses up the poison, so that nothing goes on forever. That clouds don't add up.
  - That none of it hurts the player's own.
  - That anything that slows counts, such as tar, and not only cold.
- **Not known yet:** how strong they are in a real game. That was only tested by scripts.

### Units slosh through water and squelch through fluids
- **Decided by Evan:** units that move through water make sloshing sounds, and those that move through fluids goopier ones. (#96)
- **Result:** in `main`, once per step.
- **Unconfirmed:**
  - "Fluids" are the pools that wet fights leave on the ground, from the thickness on at which feet splash them.
  - Every unit of the player's is heard, selected or not, and so are buildings that walk through fluids. Locals have none, because a crowd is one sound.
  - Larger ones slosh deeper and louder, and going into the water makes a larger splash.
  - Under water the dry step isn't heard, except for giants with their motor. In fluids both are.

### The Gazer, an eyeball with miniguns in its pupil
This adds a fourth kind to the three towers.
- **Decided by Evan:** a tower that kills large quantities of locals with light armor. It is an eyeball on a tower in a steel eyelid, with its sclera and some iris. In the dark of the pupil are three miniguns with six barrels each. Every speed upgrade adds one, the barrels are arranged anew inside the pupil, and the pupil gets wider and the iris narrower, which looks more excited. It fires dizzying streams of bullets for brief periods and blinks between them: a series of shutters comes down for as long as it reloads. The eyeball turns to its target, and the housing follows late, to get the pupil back into the middle of the opening.
- **Decided by Evan, after the first clip:** the guns are recessed into the pupil, almost like the seeds of a lotus pod. The sixth stands in the ring with the others, not in the middle. "One barrel per speed upgrade" means one more minigun with six barrels, so there are three, four, five and six of them.
- **Result:** in `main`.
- **Unconfirmed:**
  - That the eye shuts when it gets one more gun, and opens with the wider pupil.
  - The name, the key Z, the price (90 money, 40 stone, 40 timber), and that it needs a technology of its own, Rotary Barrels, after Quick Loaders.
  - The numbers: 24 volleys in 2.4 seconds, 1.6 seconds of reloading, three locals per volley, range 7. Speed upgrades fit more volleys into the same time, and the blink stays as long.
  - That it does 40% of its damage to medium and 25% to heavy armor, before the armor counts. **Replaced** by "Gazers are for light armor, and Scatter Towers break armor up close". At the same price it kills light troops about 2.5 times as fast as Gun Towers, and is worse than them against Knights.
  - That only every sixth volley carries an element, with the force of all six, or it would stun and burn all the time.
  - The other upgrades: thicker muzzles, gums and fangs around the eyelid and a throat on top for damage, more eyes on stalks for range. That it looks around and blinks now and then when nobody is there.
  - The sounds.

### Exit to desktop from the menu
- **Decided by Evan:** the menu gets an "Exit to Desktop" option.
- **Result:** in `main`, at the bottom of the menu during a run.
- **Unconfirmed:**
  - That it saves the run first, like leaving it does, and only asks if something would still be lost, because autosave is off or saving failed.
  - That "Quit" in the main menu is now called "Exit to desktop" too, and that the sector and the end of a run have no such button.

### Big fights are wet, with a fluid engine
This replaces the splats of "Natives fall the way they were shot, and the smallest splat". How everybody falls stays.
- **Decided by Evan:** things should feel wet when the player goes through tons of units, with the wetness flying around and piling up. A fluid engine in C++ does it, so that it is fast. Units have a `fluids` property that says how much they give off, 1 for a small one and up to 10 for larger ones. Spurting and spraying are encouraged. (#94) Later the same day: it dries with time, faster than the first version did.
- **Result:** in `main`. What comes out of units and locals sprays, spurts, hits walls and runs down them, and lies in pools that flow downhill and around buildings. In the cloud it takes about half a millisecond of a tick with 5,000 locals.
- **Unconfirmed:**
  - The number for each size: small 1, small to medium 2, medium 4, medium to large 6, large 8, large to huge 9, huge 10. Squads have it for each member: 1 in a Mauler or Spitter squad and 2 in a Bulwark. Workers have 1.
  - That up to 45% of it comes with hits, by the health lost, and the rest at death, and that whoever burns loses most of it as steam.
  - The colors: those of the locals are the color of the type, mostly turned to blood red. Units keep the ones they had.
  - That a thin film dries within about 40 seconds and a pool within three minutes or so. It was a minute, and more than ten for a pool, at first. That rivers and lakes thin it out.
  - That walls get splashed and whoever stands in a pool is wet up to the knees, that walking through one splashes, and that explosions throw pools up.
  - That it fades to a stain while planning, so that the cells stay readable.
  - That it is only a look: nobody slips or slows down in it. It isn't saved, so a loaded game starts dry.

### New towers aim at what the settings say
- **Decided by Evan:** the settings have defaults for what towers aim at, such as Toughest for Gun Towers and Nearest for Scatter Towers. (#93) The tooltip of the target button changes with each click, without moving the cursor off and on again. (#92)
- **Result:** in `main`. F10 has a page "Towers" with the Gun Tower, the Scatter Tower and the Mortar. Every open tooltip now follows the game, not just this one.
- **Evan agreed to:** all three start at nearest until the player changes them, and a default counts for towers built afterwards. Those that stand keep their target, also through upgrades and in saved runs.
- **Unconfirmed:** that the Juggernauts and the Citadel have no default of their own and start at nearest.

### The title and the map of the sector are on the drone feed
- **Decided by Evan:** the TERRORTOPIA title and the planet map on the campaign screen get the VHS effect.
- **Result:** in `main`. It is the same effect as over the world, bent glass included, and clicks on worlds are corrected for that.
- **Unconfirmed:** that it follows the settings of the drone feed, so F3 turns it off there too. That the background of the main menu has it as well, and that names of worlds are on the map and so get it, while panels and buttons stay sharp.

### Water keeps its look while planning
This changes how planning shows water in "Giants wade through shallow water". The rest of the ground still shows its true cells.
- **Decided by Evan:** the nice look of the water should persist at least somewhat while paused, instead of turning into tiles of colored blocks. (#90)
- **Result:** in `main`.
- **Unconfirmed:**
  - The natural shore, sand, foam and depths all stay. A pale line along the cells shows the true shore, and a blue one where water gets too deep to wade.
  - Water that is too deep is also darker, cell by cell. The checkerboard is gone from water, and the grid stays.
  - The painted shore can stray from the line by up to about a cell. The line is what counts.

### Each unit has a hide of its own
This adds to "Buildings are metal, wood is dark and oiled, and clay is modeled". Skin is still clay, and the light and the outlines stay.
- **Decided by Evan:** what is missing from the units are textures, and they should be built now. (#89)
- **Result:** in `main`, for the nine units in use. Raw muscle has strings, and there are seven hides: folds on the Warden and the Quarrier, warts on the Breaker and the Worker, scales on the Strider, stripes on the Stalker and the Woodcutter, spots on the Marksman, sewn patches on the Grinder, whose arms each have another hide, and veins on soft bellies.
- **Unconfirmed:**
  - Which unit has which hide, and what each looks like.
  - That the marks are painted dark and pale in the color of the type, so that units are still told apart by that color.
  - That the set-aside units keep plain clay until they come back (#54), and that the skin of the locals stays plain.

### The Town Hall roots itself into the ground
- **Decided by Evan:** instead of being on a pad, the "civic center" aggressively roots itself into the ground, and the roots grow with each level. (#87)
- **Result:** in `main`. The pad, the landing legs and the dark slab under the building are gone. Eight roots strike one after the other when it lands. Three more come with level II, all push further out while an upgrade is under way, and they grip once when it is done.
- **Unconfirmed:**
  - That "civic center" means the Town Hall at every level.
  - The looks: plated steel cables at first, wound in flesh with spurs of bone from II on, with armor on the Citadel and gold on the Governor's Palace. That the first level still has no flesh.
  - That thin tips reach up to three quarters of a cell past the building. One can walk and build there as before.
  - That other buildings keep their slab.

### Every blow by hand shows where it lands
This extends "Blows of giants land on what they hit" to everybody who fights hand to hand.
- **Decided by Evan:** all melee units need impact indicators too, "so it doesn't look like they're just swinging".
- **Result:** in `main`, for the player's units and the locals, against units and buildings. A blade leaves a bright cut, a spear a stab, and a hammer a burst. Pieces or sparks of what was hit fly off, as with the giants.
- **Unconfirmed:**
  - The three looks, one per type of damage, and that they grow with the reach of whoever strikes.
  - That a few are left out in a crowd: five new ones at most in a sixtieth of a second, one per half cell in 0.15 seconds. Those of giants always show.
  - That they are drawn a little closer to the camera than they land, because bodies in a crowd hid them.
  - That the Grinder has none, because its spray already shows what it hits.
  - Arrows are now thin streaks. They were drawn as balls that grew as they flew, which was a mistake.

### The quips after a research are darker, and full of puns
This changes the tone of the lines under "A quip after every research".
- **Decided by Evan:** the quips should be a bit more ominous and "crypt-keeper-punny".
- **Result:** in `main`. About two thirds of the lines are new, for every technology and every upgrade of a unit. How to write them is under "Comms lines" in `scripts/help/CLAUDE.md`.
- **Unconfirmed:** each of the lines. That it is still the quartermaster, who doesn't notice the puns, instead of a cackling host. That about a third of the old lines stay, those that say what the research does and those that were already grim. That the tutorial, the landing, the sector and the stories in the Handbook keep their tone.

### All units wade through shallow water
This extends "Giants wade through shallow water" to everybody the player commands (#88).
- **Decided by Evan:** all units can walk through shallow water, and the water shows effects as they move through it.
- **Result:** in `main`.
- **Unconfirmed:**
  - "All units" means the player's, workers included. Locals still go around, so lakes keep splitting the swarms, and the Juggernaut is a building and stays out.
  - The limits are those of the giants: up to 2 deep, at 60% speed. Whoever is sent somewhere ends on the shore.
  - Units on foot only go through water when that is quicker than around it.
  - They can shoot from the water, where locals who fight hand to hand can't follow. Stopped there, they walk ashore, unless they are fighting.
  - The look: they sink in up to the waist, rings spread from their steps and add up to a wake, and drops fly up, more from larger ones. There is no sound for it yet (there is since "Units slosh through water and squelch through fluids").

### What missions ship ramps up through the campaign
This changes "Infrastructure costs more, and every shipping mission asks for more" for the outer rings.
- **Decided by Evan:** the amounts to send to orbit are better now late in the campaign, but too high early on, so they get a ramp too.
- **Result:** in `main`, for Harvest, Quarry and Flesh Trade. The outer ring asks for a quarter of the amounts, the second for half, the third for three quarters, and the fourth for all of it. For Harvest that is 500, 1,000, 1,500 and 2,000 each of stone and timber.
- **Unconfirmed:**
  - The shares, and that they go by the ring of a world, as its danger and settlements do, and not by how many expeditions there were.
  - That prices of infrastructure stay. An outer Harvest then only pays for a Refinery, and other pieces take two or more early missions.
  - That an expedition under way when this came keeps the full amounts.

### The interface is an 80s computer
This replaces the look in "Prices are easy to see, and the interface is finer, like Diablo 2", and "the style of Warcraft 2 and StarCraft 1" as the model for it. The layout, hard pixels and the room at the edges stay.
- **Decided by Evan:** the interface should bring an 80s computer to mind, with big brown specialized buttons, like an office machine from a vault after the end of the world. Out of three mock-ups: the green bunker console ("B is really fun. Build it!"). The others were an amber desk terminal and a slim one in color.
- **Result:** in `main`. Metal cases hold green screens with visible lines, and everything to press is a molded brown key. Pause is the largest key and hangs from the top bar, Attack is a large round button and Stop a red one, demolishing is red, and the pages of the build menu are switches. The portrait of what is selected is drawn in green dots.
- **Unconfirmed:**
  - That icons of resources, pictures of buildings and units, and what matters on the minimap keep their colors, because they can't be told apart in one. The ground on the minimap is green.
  - Where the orders are: six keys on the left, Attack beside them, Stop at the top right, and the Build key of workers above.
  - Words on the keys of orders and on Pause ("GO ON" while paused). Links to the handbook are amber instead of blue.
  - The shades of green, metal and brown, how strong the lines and the reflection on the screens are, and that writing on bare metal is cream.

### Each element looks like what it is
This changes the looks under "Towers and spikes can be imbued with elements".
- **Decided by Evan:** "Lightning should arc from the tower to the unit and unit to unit, cold should produce icicles and snowflake particles, poison needs a cloud".
- **Result:** in `main`, for towers and for the spikes of walls.
- **Unconfirmed:**
  - Icicles shoot out of the ground around the hit and melt after about a second. A cloud hangs for about three.
  - Ice and clouds come at most twice a second in the same cell, and less often at spikes, so that they don't hide the fight.
  - The explosion of a Mortar keeps the color of fire, whatever the shell is imbued with.
  - A shock of a wall's spikes is a bolt too, from the wall.

### Towers and spikes can be imbued with elements
(Since 2027-01-01 a base has a limit. See "A base uses at most two elements, by the level of the Town Hall".)
- **Decided by Evan:** besides fire, towers can be imbued with cold, which slows, lightning, which may stun, bounces around and does a small amount of damage, and poison, which hurts over time. The same comes on wall spikes as rewards from doctrines. All of it in the parametric, composable way that everything else is built. Cold slows by 25%.
- **Agreed by Evan** ("yes to all recommendations"), from [the design](https://claude.ai/artifact/TLV4gWzHYebGKPqgx6npZF):
  - One element per tower, on all three towers, and another one takes its place at full price. Fire used to be only for the Scatter Tower.
  - Each is researched after Ballistics for the price of Incendiaries, and then paid for at each tower. Doctrines never hand one out for towers.
  - Lightning is one bolt per shot, to three others at most, for 20% of the hit's damage each, with a chance of 20% to stun for 1 second, 2 for metal. Poison does half of the hit's damage again over 4 seconds, and only to the living. Those in heavy armor feel half of the cold.
  - Three doctrines, Frost on the Nails, The Live Fence and Bitter Thorns, and a small modifier for each element. They stack, with each other and with Crown of Nails.
  - Elements change how fast locals go, never which way, so the route preview stays true.
  - Slowing, stunning and poison are counted in C++, and a siege in which everybody is slowed and poisoned may cost at most a tenth more. Measured in the cloud: about as much as without.
- **Unconfirmed:**
  - Names and texts of the technologies and small modifiers, the page "Elements" at the Chapel, and the letter E at towers.
  - That cold and poison spikes also work on those who stand at the wall and strike it. That whoever a shock jumps to can be stunned too, by the chance of the spikes.
  - The looks that Evan didn't name: locals turn blue or green and flicker, tips of spikes glow, and a lamp in the color of the element shows on the icon of a tower.
  - That kills by poison count for the tower that poisoned last, but for nobody in a game that was saved and loaded in between.
- **Not known yet:** how strong they are in a real game. That was only tested by scripts.

### Blows of giants land on what they hit
- **Decided by Evan:** "it's hard to tell what the animations for the giant enemies are actually hitting": look at where these animations aim, and consider adding something at the point of impact for certain interactions.
- **What was wrong:** the giants stood so close that a ram, a hammer, a lance or a drill ended behind the wall or the unit it hit. Nobody turned to the building they attacked. The Sun Mirror's ray began beside the mirror.
- **Result:** in `main`. Heavy troops and siege engines are shown at arm's length from what they attack and turn to it, and their blows, rays and shells show an impact there: a flash with rays, sparks from metal or pieces of anything else, dust, and a building that gives way a little.
- **Unconfirmed:**
  - Which ones have an impact: the heavy troops and siege engines of all three civilizations. Smaller locals only turn to the building they attack.
  - How each looks: the ram is the largest and shakes the camera a little, the hammer is a round burst, the lance a narrow one, and the drill keeps throwing sparks.
  - That standing further back is only a look, so that what they reach, and where shots at them land, stays as it was. That their first blow at a building takes half the time between two blows, because it came without a swing.
  - That the ram hangs lower and the lance points further down, so that both hit a wall and don't pass over it.

### The land beyond the map is slightly darker fog
This replaces "unexplored should look the same as inaccessible until you hit the map edge" in "The mist is a soft cutaway that follows the view", and how dark explored land is in "Fog has two levels".
- **Decided by Evan:** the edge of the map is slightly darker fog than the regular fog, and explored land that nobody sees right now is lighter than before. No reasons recorded.
- **Result:** in `main`, on the map, and for explored land on the minimap too. Older saves get the lighter look as well.
- **Unconfirmed:** that the fog beyond the map has 55% of the brightness seen from above, over 3 cells from the border, and that the difference fades towards the horizon, so that the mist still dissolves into the sky. That it holds in every mode and while the landing circle is picked. That explored land keeps about 40% of its light instead of 10%, and on the minimap 48% instead of 14%.

### Doctrines are strange rules, not percentages
This replaces what "Policies and doctrines deepen over time" and "Policies and doctrines are small bonuses" say about doctrines. For policies both still hold.
- **Decided by Evan:** the old doctrines were "poorly balanced and not enticing". They should "do weird specific things", such as a permanent change to one tower, rather than raise production in one place and lower it in another, because "part of the fun of a roguelike is seeing what build you end up with". And because it takes long to win some worlds, the reward for each must be significant.
- **Result:** in `main`. The seven old doctrines are gone. There are 21 new ones in four schools, each a rule of its own that is picked once, and 21 small modifiers that come with them, two to four with each offer, the more the further in the world is. "Campaign" in [DESIGN.md](DESIGN.md) says how it works, and the handbook lists all of them.
- **Decided by Evan, about single ones:**
  - What is offered is random, not tied to the kind of world.
  - Held Breath waits for 2 seconds, because 5 would mean once per fight. Mortar shells do half the damage, but every third brings three more. High ground gives more range too, not only damage. Raised walls can be raised again after 3 seconds.
  - Walls grow spikes, instead of bursting when they break.
  - Locals stop at Markets, and must not attack them.
  - Turned down: a bonus for holding little money, because resources pile up late in a world; gatherers who burst, and stone from the dead; and anything set off by the loss of a tower, because that rarely happens. So what sets off a rule must be common in play, and an economic one must still matter late.
- **Unconfirmed:**
  - All names, texts and numbers that aren't above, and all small modifiers. That most doctrines only give.
  - That a modifier can come up to three times and adds up, that a doctrine that was turned down can be offered again, and that a defended uprising gives one of three small modifiers.
  - That a Market which closes the only way in is attacked all the same, like a wall. That a Habitat in a wall can be broken too, as the last thing locals go for.
  - That Market Day and Burnt Offerings are in: Evan shaped the first and asked to change the second, which became a tithe on money that is held, but had not passed a verdict on either when saying to go ahead.
  - That campaigns from before trade each doctrine they have for a new pick.
- **Not known yet:** how strong they are together. That was only tested by scripts, one rule at a time, and in a siege with all of them.

### Groups go through narrow passages in their order
This adds to "Melee units pass ranged ones when a group turns": in a passage nobody passes anybody, so the order is made before it.
- **Decided by Evan:** "i'd like each set to move through smoothly in the order they'd be in if they stopped", about 6 Grinders, 7 Wardens and 8 Marksmen in corridors one cell wide.
- **Result:** in `main`. Before a passage the group lines up by its rows, and goes through one after the other at the pace of the slowest: Wardens, Grinders, then Marksmen.
- **Unconfirmed:**
  - A passage is up to two cells wide. They begin to line up nine cells before it.
  - Whoever is too early waits before the passage. A big group takes longer that way: 100 units needed about 35 seconds instead of 16 for a corridor of 13 cells, because they no longer walk through each other.
  - Whoever is in a passage already, in front of others whose turn is earlier, goes with them instead of blocking the way.
  - Nobody waits for one that fights, or that got no closer for five seconds.

### No two light units in one spot, unless they swarm
This replaces the two units to a spot under "Two light units fill a spot like a medium one" and "Locals need room to fight too".
- **Decided by Evan:** "maybe i don't want any light units to be able to occupy the same place unless they're swarming".
- **Result:** in `main`. Every light unit of the player and every foot soldier of the locals has a spot of its own where it stands.
- **Unconfirmed:**
  - Swarming means the light troops of a wave: four of them still fill a cell. The same troops at home in a territory get a spot each.
  - Locals on their way still pass through each other, whatever their size, so a wave takes the same ways and the preview stays true.
  - The player's light units who walk the same way stay 0.8 cells apart. They still slip past those who stand or come towards them. A group gets through a gap of one cell about as fast as before, up to 2 seconds later.

### Large locals need wider gaps
- **Decided by Evan:** locals of different sizes prefer ways of different widths. Light ones are suited to a corridor one cell wide, a large one only fits two or wider, and a huge one three or wider. Something too big for every gap breaks its way through.
- **Result:** in `main`, as `needs_gap` and `likes_gap` in `sizes.csv`. The route preview shows it, and says when only the large ones have too little room. This changes "locals fit through any gap of one cell".
- **Unconfirmed:**
  - Medium and medium-large ones (throwers and heavy troops) fit through one cell, but take a gap of two if it is at most about four cells further for each narrow cell.
  - War machines are the only locals that are large, so they need two cells. Large-huge counts as huge, and no local is that large yet.
  - Light ones don't look for narrow ways. They take the quickest, which is often the narrow one because the others leave it.
  - Between cliffs, trees and water everybody fits, however narrow it is.
  - A large one that is walled in where it is too narrow breaks out instead of squeezing on.

### Explosions upset the drone feed
- **Decided by Evan:** explosions around the camera cause fitting problems on the VHS feed, with a setting of its own under the drone options.
- **Result:** in `main`, as "Explosions" on the page "Drone feed".
- **Unconfirmed:** what the problems are: torn and jumping lines, snow, colors that turn and get lost, and a picture that bounces and gets darker, for up to about a second. That it starts at 60%. That size and distance to the camera decide how much, that each does less in a long barrage, and that explosions the player can't see do nothing. That moving the slider shows an example.

### Monstrous, but everything has a function
- **Decided by Evan:** while the units are monstrous, everything on them must appear to have a function.
- **Result:** in `main`, for the units in use and the Mauler, upgrades included. The rule is in "Every part has a job" in `art/CLAUDE.md`.
- **Unconfirmed:**
  - The chrome stays angular, but its random panels became armor plates, vents and pumps.
  - The Marksman's four thin arms hold spare shells. The Stalker has an eye at the end of its tail, to look over walls. The Warden's second head looks backwards.
  - The Breaker's Giant Killer and the Strider's Heavy Gun have hoses from their tanks to what these drive. The pistons at the workers' hips now reach the thighs.
  - Gone are a spike and a spare mouth from the Mauler's upgrades, a rod from the Stalker's Keen Eyes, and balls of goo at the Strider's knees.
- **Decided by Evan:** the small hooked legs along the Stalker's tail stay, though they touch nothing: "they're a good style addition".
- **Decided by Evan:** style additions are fine if they fit the character: "i'm not opposed to style additions that fit the character".
- **Open:** buildings and units that are set aside were not checked.

### Damage is one number, and the interface keeps away from the edges
- **Decided by Evan:** what does damage in several ways shows the one that is primarily used as its Damage, and the others in the tooltip of that. And the interface gets a bit of room at the edges and corners of the screen, because it felt crowded there. Then, having seen it: the top bar can be right up against the top of the window, and the sector screen of the campaign gets the same room as everything else.
- **Result:** in `main`. Stomps, bursts, thorns, landing on somebody and the attack for up close are in the tooltip, each with how often and how far. This replaces the tiles for them in the entry about a tile per stat, and that the panels stand at the edge of the window with part of their frame beyond it.
- **Unconfirmed:** that the attack always counts as the primary one, also for the Martyr. That there are 12 units of room, with the map behind them. At 1280 units, the narrowest window, what is selected has less room for it: eight icons in a row and not nine. That the ends of the top bar keep the same room at the left and right.

### Tubes have a clear start and end
- **Decided by Evan:** tubes that are meant to connect to something have a clearly defined start and end point.
- **Result:** in `main`, for the units in use and the Mauler, upgrades included. Hoses go from one chrome socket to another, and each socket sits on the part it moves with. The rule is in "Hoses have two ends" in `art/CLAUDE.md`.
- **Unconfirmed:** what each hose connects, such as a tank and the arm it drives, and that some units have one hose less than before. Units that are set aside still have the old hoses.

### All units in use get clear muscles
- **Decided by Evan:** the Mauler's new look is fun, and the other units in use are reworked with the same principles.
- **Result:** in `main`, for the Breaker, Strider, Warden, Grinder, Marksman, worker, woodcutter and quarrier.
- **Unconfirmed:**
  - The Stalker keeps its look, because Evan called it very successful. Only its hose changed.
  - The Grinder's body stays soft, and only its three borrowed arms and its legs are muscled.
  - The Breaker's and the Strider's raw muscle is a darker red, because the usual one was lost beside orange. The Strider's four legs are of muscle instead of grey, and the Marksman's legs are in its color.

### Locals need room to fight too
This changes "Two light units fill a spot like a medium one", where it said that it doesn't count for locals.
- **Decided by Evan:** melee units could still stack up in a single spot, and the limit was meant for the enemies as well.
- **Result:** in `main`. Two foot soldiers fill a cell where they fight, and larger locals need one of their own. Whoever finds it full goes to the nearest cell from where it can hit, or waits behind the others. Before, more than 80 soldiers or 300 light troops could stand in one cell at a wall. Of the player's units, those in medium armor that don't close the way (Lures, Revenants, Martyrs) no longer stack either, and those who run at an enemy look for room before they get there.
- **Unconfirmed:**
  - Four light troops fill a cell instead of two (`shares` in `sizes.csv`), so that they stay the dense swarm.
  - It only counts where they stand. On their way they still pass through each other, so a wave takes the same ways, and a narrow gap doesn't slow it down.
  - Those who wait at a building press on from behind, with 70% of their damage, and shooters shoot over the others. Otherwise a closed ring of walls would hold against almost anybody. With it, a wall falls about as fast as before: 88 s for 300 soldiers both times, and 84 s for 600 light troops, which was 64 s.
  - Those who wait for room at one of the player's units do nothing until they have it. Those at a wall may turn to the wall beside it.
  - If there is no room anywhere near, they stand closer together.
- **What follows from it:** towers with a splash hit fewer at a time, because there are no heaps any more. In a siege by 5,000, with 50 towers, 66 locals fell in 4 seconds instead of 660. With ten towers and a wave of 400 to 700, all of them fell in about the same time as before, spread more evenly.

### Up to 5,000 locals at once
- **Decided by Evan:** the most should be around 5,000. That is read as the locals alive at once. The player's own units keep their limit of 200.
- **Result:** in `main`. The scripts were made quicker first, so that 5,000 cost less than 3,000 did before. Waves are as large as they were; more of a big one can be alive at once.
- **Unconfirmed:** a splash that loses force with everybody it hits ends when less than 0.1% is left. Resources in the top bar are up to 0.1 s behind in a fight, like the rest of the interface.

## 2026-12-30

### The first harvest of a world is brutal, and then it trickles
- **Decided by Evan:** the first harvest of a world is brutal and exhausting. From then on it is a slow trickle, while the world is subjugated. So what held worlds bring in stays small and doesn't go up with the amounts that missions ship.
- **Why:** the larger amounts are there to balance the higher number of locals.

### Locals die dramatically, and giants fall apart as they get hurt
- **Decided by Evan:** every enemy, light and giant, dies as extravagantly as the player's units do, whatever kills it. Deaths by explosives and by other weapons must be clearly different (#69). One can see the very large enemies fall apart as they get closer to death.
- **Result:** in `main`, for all 24 kinds. Explosions tear them into charred pieces that fly far and trail smoke. Other weapons make them spin, fall, lose their head, fly off or come apart in two halves, with fluid instead of smoke. Those on fire flail about. The ram, the Sun Mirror, the Steam Tank, the knight, the automaton and the walker lose their parts one by one while they fight, down to the crew inside, then smoke and burn. Machines blow up in the end.
- **Replaces** the part of "Units no longer just disappear" that left locals out.
- **Unconfirmed:**
  - Which weapon does what: cuts halve, blunt blows launch, shots spin or take off heads, and how often. That most still only fall, so that the rest stands out.
  - Which parts come off, and at which share of the health lost. That one who is healed gets them back, because the look follows the health it has.
  - That the explosion of a dying machine is only a look and hurts nobody.
  - The limits: at most 16 locals in one tick die the long way, or 32 in an explosion, 50 at a time, and 240 pieces lie around. Beyond that they fall or splat as before, and so do those out of sight.
- **Cost:** in the siege with 5,000 locals the frame rate is the same as before, about 80 per second. The worst frame is 37 ms instead of 33.

### Infrastructure costs more, and every shipping mission asks for more
Follows from "Harvest asks for far more, and rockets keep going by themselves".
- **Decided by Evan:** what a mission ships still lands in the stockpile, and infrastructure gets more expensive instead. Quarry and Flesh Trade go up as well.
- **Result:** in `main`. Quarry asks for 4,000 stone instead of 300, and Flesh Trade for 4,000 organic material instead of 250, so all three missions take 80 launches. An Orbital Dock costs 1,300 stone (was 100), a Gene Archive 1,200 organic material (was 100), a Garrison 1,200 stone and 800 timber (was 100 and 60), and a Refinery 400 timber (was 80).
- **Unconfirmed:** all of these numbers. One shipping mission pays for one to three pieces. The money they cost stayed the same, because missions don't bring in more of it. (Since replaced, see "Infrastructure costs more money too".) The Refinery went up less, because it only adds 60 to 80 resources per cycle, and even so it takes five or more cycles to earn back its price. What worlds bring in stayed as it was, at most 80 per cycle, which is little next to these prices.

### A gentler step up to the locals that tear down walls
- **Decided by Evan:** the way in size and difficulty from the weakest locals to those that tear down walls is more gradual. More locals that withstand fire and hit walls and towers come early, as a cue to strengthen the defenses. The hard part comes later, when there is more of a maze. More variety in size also looks better.
- **Why:** they went from none to several war machines at once and weren't prepared. In the record of that game the second wave had seven Covered Rams, nothing of a size in between, and the towers killed none of them.
- **Result:** in `main`. This changes how many war machines lead a wave, which went by its strength alone, up to twelve the first time.
- **Unconfirmed:**
  - A new role, the throwers: the Discus Thrower, the Quarryman and the Grenadier. They are of medium size, take 16 shots of a Gun Tower where a foot soldier takes 4 to 6, and throw at what is beside their way from up to 4 cells. One alone can't bring down a wall, two can. Their names, looks, stories and loot.
  - Throwers are in every wave from the second on, for 12% of its strength (10% in the Barrens), and heavy troops from the third on, for 5 to 10%, also in the Barrens and the Fenland, which had none.
  - One war machine the first time, one more each time after that, and twice as many in the final assault. The rest of their quarter goes to throwers and heavy troops, so a wave is as strong as before.
  - Light troops and shooters are a little smaller. The others are larger, heavy troops and war machines by a tenth. Those of one type differ by up to 20% for light troops and 5% for war machines. Only the looks change.
  - They borrow the voices of their people, and a sling for the throw.

### Clear muscles beside the globs
- **Decided by Evan:** the globby look of the units stays, with some contrast from well-defined, clear musculature, which makes designs pop. The Stalker is very successful at it. The Mauler gets it next, and what is learned from it is written down for later models.
- **Result:** in `main`, for the Mauler and what its upgrades add. The tips are in "Muscle against globs" in `art/CLAUDE.md`.
- **Unconfirmed:** the design. That its shoulder blades, one upper arm and its calves are raw and red, that its belly is soft and pale, and that its legs are in its color instead of grey. That the wooden beam, the sling and one of the two sacs are gone, because they hid its back. That Hide lies along the muscles, and Wall of Flesh only adds soft flesh around its waist, with one mouth instead of two. (Which units follow is since settled, see "All units in use get clear muscles".)

### Harvest asks for far more, and rockets keep going by themselves
- **Decided by Evan:** what has to be sent to orbit to complete a Harvest mission goes up 10 to 20 times. Rockets can be scheduled to go again and again, instead of being launched by hand each time.
- **Result:** in `main`. Harvest asks for 2,000 stone and 2,000 timber, instead of 150 of each. A Launch Pad has a third page, "Keep sending to orbit", where each resource is switched on or off.
- **Unconfirmed:**
  - 2,000, which is about 13 times as much. At 50 for each launch and 20 seconds, that is 80 launches and 800 money in fees: some 27 minutes with one pad, and half of that with two. The capacity, time and fee of the pad stayed as they were.
  - That Quarry (300 stone) and Flesh Trade (250 organic material) stayed as they were, because Evan named Harvest. (Since replaced, see "Infrastructure costs more, and every shipping mission asks for more".)
  - Resources on the schedule of one pad take turns. What can't be paid for is passed over and waits, and nothing is kept back for building. The switch is for all selected pads. Only sending up can repeat. Shipments that repeat aren't announced one by one. A pad that is demolished and put back with undo keeps its schedule.
- **Open:** all of it still lands in the stockpile, as before. Infrastructure costs around 100 of a resource, so one Harvest now pays for all of it in a campaign. (Since settled, see the same entry.)

### Tooltips show facts, and the build menu has tabs
Evan found the menu at the bottom right "functional but not nice to use", and the tooltips "full of LLM-flavored over-explanation instead of the clear, icon and color assisted descriptions elsewhere". The Worker's description in the panel of what is selected was "way too much information", and "not useful for anyone who has played the game even one session".
- **Decided by Evan:** both get cleaned up. Tooltips are clear and use icons and color, and what is selected isn't explained in sentences.
- **Result:** in `main`. A tooltip is a `Tip`: a name, what is missing, the price, and icons with numbers that come from the parts of the type. The descriptions of about a hundred data files are cut to a short line, or to nothing where the numbers say it all.
- **Unconfirmed:**
  - The menu: one page of the build menu is always open, starting with Civic, with three tabs above it, so a building is one click away and not two. The panel is 30 units higher for them. Buttons are wider, with larger prices, a padlock instead of the price while something is locked, and sunken places where there is no button.
  - Back is a small arrow at the left end of that row. It replaces the tall arrow in "Cancel and Back are never the same button". Going back from a page of the build menu is gone, since there is nothing above it.
  - Tooltips: which facts there are, and each short line. That green and red percentages say which armor an attack is good and bad against. That a tooltip of a command always stands above the menu, at the right.
  - What is selected: a building shows its income and the like as icons, and its short line only in the tooltip of its picture. That a right click moves the flag of a building is no longer said there. Hints while placing are shorter too, and don't mention the right click that stops it.

### The landing page shows progress in clips and words
- **Decided by Evan:** new pictures for the landing page, and more detail about the progress, since what was added doesn't show well in the kind of screenshots it had.
- **Result:** in `main`. A section with the same battle on the first day and now, clips with sound of what is new in 0.5.0, and a list of what is only noticed while playing.
- **Unconfirmed:** what it shows and its words. That the clips play by themselves without sound while they are in view.

### Debug mode is free and unlocked
Debug mode has no resource constraints and no prerequisites.
- **Why:** Evan wants more tools there, to test things quickly, and these two would help most right away.
- **Result:** in `main`. It replaces that costs, supplies and needed research stay as they are in debug mode.
- **Unconfirmed:** that both are on from the start, each with a button that turns it off; that upkeep and the limit from supplies go too; that prices are still shown; that technologies are unlocked rather than known, so their bonuses only count once they are ordered; and that the levels of a building or unit still come one after the other.

### A quip after every research
- **Decided by Evan:** the quartermaster says a random line after everything that is researched, also if several are done at once. The more different lines there are, the better.
- **Result:** in `main`. Announcements wait for each other and are all said in full.
- **Unconfirmed:** the lines, eight or nine for each technology and six for each upgrade of a unit. That there is no limit to how many announcements can wait, and that one the tutorial cuts off goes on afterwards.

### The quartermaster announces research, and has a voice
- **Decided by Evan:** that the quartermaster appears and says "... is known" when a technology is done, and then a random line that fits it. That a sound that is less aggressive comes first, and the text then appears quickly, letter by letter, with a chittering in place of a voice, as an older space shooter did. The sounds are our own.
- **Result:** in `main`. It takes the place of the message at the bottom. The same voice is heard in the tutorial, at the landing and in the sector.
- **Unconfirmed:** each of the lines. That the quartermaster finishes what is being said first. (How many lines there are, and what happens if several technologies are done at once: see "A quip after every research" under 2026-12-30.) How both sounds sound, and that they have a volume of their own in the settings, which starts at 80%.

### Two more melee units: the Warden and the Grinder
- **Decided by Evan:** a unit between the Stalker and the Mauler that does slashing damage and can form a shield wall, a kind of mutated foot soldier with sword and shield grafted to their limbs. And one against small crowds of weak enemies that does something similar to the Scatter Tower: roughly human height but wide, with a hopper on top that it jams body parts into from a sack on its back, which grinds them up and forcefully shoots them out of the front. Their looks have more metal than wood and cloth, dark oiled wood, very little cloth, and clay that is chunkier than before.
- **Result:** in `main`, both trained at the Barracks. The shield wall is an order (W), see "Shield wall" in `DESIGN.md`.
- **Changed by Evan the same day, about the Grinder:** its sound was backwards. It builds up a critical mass of viscera with more whirring and wetness, and then launches it. Its body is the color of flesh, and arms in other colors that clearly don't belong to it grab from the sack and put the parts into the hopper. Then, after hearing it: meat that bounces on top of the sound, like ground beef thrown at a wall. And it has no arms of its own, but is only a torso that houses the grinder, with the arms of others grafted on.
- **Unconfirmed:**
  - The Grinder builds up for 0.9 of its 1.8 seconds, the first time too, and turns with its target meanwhile. Side by side in scripts, it does no worse against crowds than without. That there are three arms, blue, yellow and purple, of which two fetch and the third rams the meat down, and that its throat swells. That it keeps its legs, since it has to walk, and that a motor with a flywheel turns the mincer now that no arm does.
  - Their names, prices, stories, upgrades and icons.
  - The Warden is as large as a Stalker, costs 25 money and 5 timber and needs no research. It lasts much longer and does little damage. In scripts, five in a wall still held after 100 seconds against a heavy local that killed five Stalkers in 48.
  - The shield wall: that W raises and lowers it, that each closes one cell and is fought by three at a time, 35% less damage, half speed, up to 12 side by side, and that those in it never leave their place.
  - The Grinder is as large as a Breaker, costs 45 money and 15 organic material and needs Grafting. Its blast reaches 3.2 cells, with all of its damage up to 1.4 and 30% of it at the end. In scripts, one beats 35 of the weakest locals in 22 seconds where a Breaker takes 31, and loses to ten foot soldiers or a single heavy local. It shows no mark on the ground before it shoots.

### Adding a unit is a skill
- **Decided by Evan:** the way to a new unit is tracked while these two are made, and becomes the skill `/add-unit`: describe a unit, and it goes through it step by step.
- **Result:** in `main`, `.claude/skills/add-unit/`.
- **Unconfirmed:** its steps, and that it asks Evan first only if a unit needs a new system.

### Two light units fill a spot like a medium one
(Two to a spot was **replaced** by one, see "No two light units in one spot, unless they swarm".)
Light units still move freely past each other. But two in a single space act like a unit in medium armor stands there, so no third one stands with them.
- **Why:** they could compress too much, a huge number in a very small space. This should help with positioning in combat.
- **Result:** in `main`, for the player's units.
- **Unconfirmed:** that it is about room only, so the two keep their light armor and don't close the way for locals. That it doesn't count for locals, whose dense swarms Evan likes (since replaced, see "Locals need room to fight too"). That a spot is as large as a cell, that whoever stood there first stays, and that one without room at its enemy goes for another one or waits right behind. That it doesn't count for those at work or dug in.

### The faction keeps one technology after every world
- **Decided by Evan:** as a bonus at the end of a round, the player picks one technology they researched and brings it forward. It can't be used to leapfrog: everything a technology needs must have been kept before. It lasts for the campaign and no longer.
- **Result:** in `main`. After a won expedition the sector asks for it, after the doctrine. This changes "The tech tree is fixed and starts over on every world", and is the one exception to "Nothing skips a step of the way up".
- **Unconfirmed:** that only a won expedition gives one, defended uprisings included. That it has to have been researched on that world. That one which needs a level of the Town Hall waits for that level on every world. That upgrades of units can't be kept. That a kept technology works without the building that researches it, so Breakers can be trained without a Laboratory once Grafting is kept. That nothing is offered if nothing researched there can be kept.

### Buildings are metal, wood is dark and oiled, and clay is modeled
- **Decided by Evan**, after seeing the four materials in the game: the Town Hall should be more metal than wood and cloth, and all buildings used wood in places where metal is more appropriate. Cloth is used sparingly. Wood is dark and oiled. Clay should look like something between what it was and the characters of the game Clayfighter. That game only says how clay looks: designs stay our own.
- **Unconfirmed:**
  - Where wood stays on the player's buildings: beams, posts, rims and handles. Walls and towers are riveted plates now, and awnings are striped sheet metal. Flags and a rag or an apron on some units are the only cloth of the player.
  - That locals keep their wooden machines, only darker, and their clothes, and that the red and blue roofs of the kingdom are shingles instead of cloth.
  - That clay is lit softly while everything else keeps its hard steps, with thumb marks one can see, and that arms and fingers of the player's units are thicker.

### Gear moves with the body
- **Decided by Evan**, who saw that the helmet of the Man-at-Arms stays behind when its head turns: animations must be in sync with the equipment.
- **Result:** in `main`. Helmets, hoods, masks and plumes of all locals on foot turn with the head, and the blade of a halberd and the stock of a rifle with their shaft. The same was found and fixed on upgrades of the Marksman, the Stalker, the Lure, the Revenant and the Mender, and on the loincloth of the Warden. `art/slips.py` finds such cases by measuring, and the rule is in `art/CLAUDE.md`.

### The Stalker, the Breaker and the Strider sound like what they are made of
- **Decided by Evan**, after comparing them with the sounds they had: the stacked steps, blows and deaths of all three are good "for now", so they replace the old ones.
- **Result:** in `main`, as loud as what they replace. The Stalker and the Breaker have a death of their own, which was the same for both.
- **Unconfirmed:** the amounts of their parts, and the thud that was put behind the blows in the direct feed because the stacked ones had less bass. From high up, the blows go without it. The Grinder and the Revenant shared sounds with them and keep the old ones, and three giants or more keep the foot without a motor.

### The materials have a style guide
- **Decided by Evan:** there is a style guide, and instructions for how to bundle sounds based on materials.
- **Result:** both are in `resources/materials/CLAUDE.md`. `art/made_of.py parts` reads from a model which materials to begin with, and `art/stacker/` can now make files for the steps, blows, hits and deaths of units.
- **Unconfirmed:** that new units get their sounds this way from now on, while the ones in the game stay until Evan has listened (#77; three have been replaced since). How the amounts follow from the model, what each material must never look like, and that what moves, such as pistons and hoses, is still added by hand.

### What something is made of follows from its model
- **Decided by Evan:** everything that follows from a material is bundled, so that it isn't decided piece by piece (#81). Evan approved this design:
  - One file per material, metal, wood, cloth, flesh and stone (`rock` in the files), has everything: which tiles show it, how it burns, and what shots and blows on it sound like.
  - The game works out from the model what a thing is made of, by how much of its surface shows each material. A data file can overrule that.
- **Result:** seven buildings that counted as rock are metal now: Walls, the Barracks, Mortars, Scatter Towers, the Laboratory, the Chapel of Trajectories and the Masons' Cloister. So is the watchtower of the industrial nations. Everybody else counts as before.
- **Unconfirmed:**
  - Units and locals count as flesh once 5% of what one sees of them is flesh, whatever they wear. Buildings never do, however much has grown over them, so that the later Juggernauts and Town Halls don't burn.
  - Four are overruled, to keep them as they were: the kingdoms' knight and war machine and the Strider are metal, and the Courtyard House of the city-states is stone, though its plaster looks like cloth.
  - The sounds of shots that hit stone, wood and cloth. Local buildings made no sound when they were shot. And that a blow on the Strider clanks like one on a building, because both are metal.
  - How cloth burns: more easily than wood, and for a shorter time. Nothing counts as cloth yet.
- Replaces what each thing is made of in "Everything is made of shared parts and materials".

### Metal is brushed and dented, with shiny spots
- **Decided by Evan:** metal should be more brushed, with dents and occasional shiny spots.
- **Unconfirmed:** that brushed metal only shines softly, while spots, the rims of dents and edges still mirror sharply. That locals' metal looks the same.

### The player's buildings don't burn
- **Decided by Evan:** Gun Towers, Habitats, Markets and Forestry Stations no longer burn like wood, now that they look like metal. Replaces "Tower I and the Forestry Station wood" in "Everything is made of shared parts and materials".
- **Follows from it:** none of the player's buildings burns now. Fire is a danger to forests and to whoever stands in it. Fire carriers still damage buildings when they burst.

### The Marksman has a gun for a head
- **Decided by Evan:** the gun is its head instead of something it holds in front of its face, and its hands really hold the gun up.
- **Unconfirmed:** its one eye is the scope, and its mouth is the muzzle. The right hand lets go to load.

### Up to 3,000 locals at once
**Replaced on 2026-12-31** by "Up to 5,000 locals at once".

- **Decided by Evan:** around 3,000 locals is where the game starts to feel right, but it got slow there. Evan chose to put the faster swarm code into the game and to raise the limit to 3,000 (was 2,000). This replaces "Up to 2000 natives at once".
- **Why it was slow:** the scripts, not the graphics card. What every local does in every tick is now in C++.
- **Result:** in `main`. Locals take exactly the same ways as before, and fights end the same. Big waves are denser, because more of them can be alive at once. Waves themselves are as large as they were.
- **Unconfirmed:**
  - When a computer can't keep up, the game runs slower for a moment. Before, it caught up on up to 8 ticks per picture, which made it stutter at 3 to 6 pictures per second. Now it is 2.
  - Locals that attack a building look for a better target every 8th tick, or when they can strike.

### Buildings and units will be made of metal, wood, cloth and clay
- **Decided by Evan:** everything built and everybody in the world is to be made of four materials, metal, wood, cloth and clay or putty, with more advanced shaders to give more life to the world. Of two trial versions, a comic one with outlines and a soft one like a miniature, Evan chose the comic one. Its metal should have more sheen, reflections and edge.
- **Result:** in `main`, for all buildings, the player's units and the three civilizations. Evan liked the shinier metal and said to start building it. The comic look with its outlines stays. With 2000 locals the graphics card needs at most 0.3 ms more per frame.
- **Decided by Evan:** the vat of the Barracks is always full of goo.
- **Unconfirmed:** that clay stands for flesh, bone, brick and stone. How much of the player's chrome became wood, such as the plates of walls (since changed, see "Buildings are metal, wood is dark and oiled, and clay is modeled"). That metal is worn bare along its edges, that cloth stirs in the wind, and that clay moves a little as if it were touched between frames. That machines and shields of the locals are painted metal in their color, and only clothes, flags and awnings are cloth. That trees, rocks and the ground keep their old textures.

### The Mortar disperses crowds more than it kills
(Its damage of 60 was **replaced** by 200 on 2026-12-31, see "Towers get the roles Evan gave them".)

- **Decided by Evan:** the damage of Mortars was "still too high given how effective they are at dispersing crowds".
- **Result:** in `main`. 60 damage (was 120). How they throw a crowd, their splash and how it falls off stay as they were.
- **Unconfirmed:**
  - The number. A shell without upgrades no longer kills even the lightest local (80 health), and with the first damage upgrade it kills one. It is halved against large locals too, so Gun Towers are now clearly better at those. That the price stays.
  - In scripted fights with a ring of walls and towers without upgrades, six Mortars alone killed 76 of 514 locals, where it was 255. Four Scatter Towers at the gap with four Mortars behind them still held 910 locals on two maps, with the Mortars making 26% of the kills instead of 32%.

### Sounds are modeled as several things that happen
- **Decided by Evan:** what units sound like is stacked from what they are made of, tied to the materials of the visual overhaul. It comes after that overhaul (issues #76 and #77).
- **Why:** it makes large monstrosities easier, and lets us try many units at a time. Evan also thinks that the marches and guns were hurt by being single sourced, instead of modeling the multiple things that happen in them.
- **Result:** units are not in the game. There are examples on a page outside of it, which Evan called a big step up. Their parts and amounts are **Unconfirmed**. Guns and marches are, see "Guns and marches are stacked in the game".

### One page to look at everything and comment on it
- **Decided by Evan:** all tools for sound on a single page that a skill opens, with tabs for the sounds and the stacks, a dropdown for each unit, building and crowd beside the whole list, and feedback that stays between uses. Then wider: a unit editor that shows a unit, its sounds, its attributes and its model, for balancing, where Evan can comment on it directly.
- **Result:** in `main`, `editor/` and the skill `/unit-editor`. There is one page that gets updated, and this replaces that every round of shaping gets a page of its own, in the entry about the skill for the sound page.
- **Unconfirmed:** that a number can be changed on the page as a proposal, and that a comment can sit on a spot of the model. That a comment stays open until Claude answers it on the page. That units that aren't trained any more are at the end of the list.

### Guns and marches are stacked in the game
- **Decided by Evan:** implement the gun and marching sounds of the stacker page now, without waiting for the material overhaul. What units sound like otherwise still waits for it (issue #77).
- **Result:** in `main`. Every gun is a lock, a crack, a blast, a boom, a barrel, a recoil, a casing, a living throat and an echo, and a march is many people with their own pace, gear and breath (`art/stacker/`). A few locals and a whole column sound different. The Scatter Gun keeps Evan's rhythm of two snaps on "1 &", then "3" and "4". This replaces the shaped guns in "Evan's own guns and blows", and that all firearms start from the Bolt Gun.
- **Unconfirmed:**
  - The amounts, because Evan changed none on the page. Those of the Cannon and the Spike Rail, which weren't on it.
  - On "3" and "4" the Scatter Gun is pumped by hand, instead of shooting again.
  - Through the drone, a gun has no echo and no throat. Every gun has five versions instead of three.
  - The footsteps of Evan's own light and heavy units are single steps out of the march of their column, without the engine and with less treble than on the page, because Evan found treble in footsteps too much.
  - Everything is as loud as what it replaces, but the Spike Rail, the Rifle and the Great Gun differ by up to 1.4 decibels.

### The glass of the drone feed warps the picture near the edges
- **Decided by Evan:** the barreling at the edges of the screen is nice, but needs more visual distortion there, which warps color and the perception of the geometry.
- **Result:** in `main`, as part of "Glass". This replaces that the picture isn't bent, in "The screen can look like an 80s drone feed, and there are settings". Clicks and labels are corrected for it.
- **Unconfirmed:** how strong it is, and that the middle half stays straight. That shapes stretch and then get squeezed, edges get red and blue fringes, colors drift towards the rim and it is less sharp. That only the colors warp when the feed lies over the interface.

### Wet sounds have the same depth as the front line
- **Decided by Evan:** the sounds of the front line are great, and the wet ones should get equivalent depth.
- **Result:** in `main`. Hits are heard near, in the middle and afar side by side, each with places of its own. The squish close by is longer and deeper, and there is a low version for afar.
- **Unconfirmed:** that depth means both distance and bass, and that clanks on metal got the same.

### The Scatter Tower is for close up
- **Decided by Evan:** it needs significantly less range, because it overlaps "way too much with guns". It has to be good at stopping things in front of a Mortar and not much further. Its damage may fall off over a longer distance, but the most is "basically right in front of the tower".
- **Result:** in `main`. Range 5 (was 6.5), all of its damage up to 2 cells away, and a fifth of it at the end. `full_range` and `far_share` in the combat tables, which any attack of the player can have. This replaces its range in "Three kinds of tower, with damage, speed and range as separate upgrades".
- **Unconfirmed:**
  - The three numbers. A Mortar can't hit closer than 4.5 cells, so the range ends just past that. That its damage up close stays 20, and its splash 2. That the range upgrade moves both distances out, to 7.25 and 2.9 cells at level III. That everybody in the splash is measured by their own distance from the tower. That higher ground stretches both.
  - The second, fainter line on the ground around where it does all of its damage.
  - In scripted fights against 514 locals with a ring of walls, on two maps, four Scatter Towers at the gap with two Mortars behind them held as before, and four Gun Towers in their place didn't. Where they don't stand at the gap they do far less: six of them on the wrong side of the ring killed 7, where it was 393.

### The front line is louder and deeper than the drone
- **Decided by Evan:** it was louder through the drone than on a unit at the front line, which should have a more believable depth. Towers hitting things should squish, because all the sound came from the tower.
- **Result:** in `main`. In scripted fights the direct feed is now 4 to 10 decibels louder than the drone, a large one varying by 2 or 3 from run to run. In a large one it was 1 to 3. What is near is clear, the middle is duller with some echo, and the rest of the front rumbles from up to 45 cells away. Shots are heard where they hit.
- **Unconfirmed:** that the drone got 4 decibels quieter for it, and its crackle with it, so music and alerts stand out more there. The three distances, and how much echo they have. That hits on metal clank instead of squishing, that a hit is heard once the shot arrives, that shots of units do the same as those of towers, and that shot buildings of the locals make no sound yet.

### New sound pages come from a skill
- **Decided by Evan:** making a new page to tune the sounds is a skill, because they want to return to it often.
- **Result:** in `main`, `.claude/skills/sound-shaper/`. A new page starts from the sounds as they are in the game now, and its result goes on top of the earlier rounds. **Replaced** on 2026-12-30 by "One page to look at everything and comment on it".
- **Unconfirmed:** that each round gets a page of its own. That the volume set on a page counts as it is, unless Evan asks to even the sounds out.

### Upgrades of towers are researched before they can be bought
- **Decided by Evan:** the player has to research the upgrades of towers, and applying them costs something as well.
- **Result:** in `main`. Three new technologies at the Chapel of Trajectories open Damage, Speed and Range up to level II, and Ballistics opens level III as before. Applying them already had a price at each tower, which stays: 25, 45 and 80 money for the three levels with some stone or timber, 60 money and 20 stone for Piercing, 40 money and 20 organic material for Fire. This changes "Research is split over a building for each discipline", where levels I and II needed no research.
- **Unconfirmed:** the names Heavy Loads, Quick Loaders, Long Barrels and Tungsten Cores, and their prices: 60 money, 30 stone or timber and 30 seconds each, and 100 money, 40 stone and 45 seconds for the last. That one research opens two levels, rather than one for every level. That Piercing has a research of its own after Ballistics, while Fire keeps Incendiaries. That the prices at the tower stay as they were. That everything about towers is on one page of the Chapel (T). That towers in older saved games keep their upgrades, but need the research for the next ones.

### Point releases are published by GitHub
- **Decided by Evan:** there has to be a faster way to publish point updates.
- **Result:** one step on GitHub builds, tests and publishes `main`, and the download is less than half as large. "Releases" in [TECH.md](TECH.md) says how. This replaces building in the cloud and publishing from Evan's PC.
- **Unconfirmed:** that it never publishes by itself after a push. That the unpacked game takes about 840 MB instead of 360 for the smaller download. That Defender no longer scans each release. The words in every release.

### Walls are kept in groups under the numbers, like units
- **Decided by Evan:** walls can be put into groups that share the hotkeys of unit groups, to raise and lower groups of walls for different scenarios.
- **Result:** in `main`. The numbers took any building already, but walls that were lost and rebuilt dropped out, and a group could come back with its towers leading, where L and A do nothing.
- **Unconfirmed:** that units and walls share the ten numbers, but not a group. That whatever of the same kind is built in the place of a lost building takes its place in the group, for all buildings that can't walk. That the type that led when the group was kept leads again. That a number only selects, and L or A does the rest.

### Selecting all walls goes by whether they are lowered
- **Decided by Evan:** "select all" takes the state of a wall into account, lowered or raised, and only matches the same kind.
- **Result:** in `main`. A double click or Ctrl+click on a lowered wall takes the lowered ones in view, and on a standing wall the standing ones.
- **Unconfirmed:** that a wall counts as it looks: one that is still going down stands, and one that waits to come up is lowered. That a box or Shift still takes both together.

### Walls can be lowered and raised, once that is researched
- **Decided by Evan:** the player can research walls that can be lowered.
- **Result:** in `main`. "Kneeling Walls" at the Masons' Cloister, then L lowers the selected walls and A raises them. `LowerAbility` and `Lowering`.
- **Why raising has a limit:** locals take the shortest way, so whoever opens one gate and closes another can send a wave back and forth. In a test with 150 locals and two gates 58 cells apart, half of them were inside after 4 seconds if nobody did that, and after about 210 seconds if somebody kept at it. With the limit it was 38 seconds. So it helps once or twice, but can't hold a wave for good.
- **Unconfirmed:** the name, and that it comes after Dressed Stone, for 100 money, 40 stone and 40 seconds. That it is for all walls, those that stand included, and that lowering is free. That a wall closes the way until it is all the way down, after 1.5 seconds, and again as soon as it starts to rise. That it waits to rise while somebody is on it. That once walls were raised while a wave is on its way, no others rise for 15 seconds, and twice as long after each further time, until the wave is over. That towers in walls can't be lowered. That lowered walls can't be hit, and nothing can be built on them.

### The weakest locals survive a couple of shots
- **Decided by Evan:** the weakest enemies were considerably too weak and never got up a critical mass to get past even a small set of towers. They survive a couple of shots, so that they can push through eventually, and 500 of them are a little tricky to survive without some mazing.
- **Decided by Evan:** the scale the mazing should get to is late-game Wintermaul Wars from the era of Warcraft 3. That is a direction to tune towards; nothing is built for it yet (#56, #57, #44).
- **Why it was so:** every shot of a Gun or Scatter Tower killed one, also in splash. In Evan's last recorded game 12 towers beat 556, 945 and 1,338 locals, and the Town Hall wasn't touched.
- **Result:** in `main`. Two new jobs in `jobs.csv`, `swarm` for light troops and `foot` for foot soldiers. This replaces the first wave and its size in "Waves runs and uprisings start with a horde, and waves can be called early".
- **Unconfirmed:**
  - Light troops have 80 health (was 23): a Gun Tower without upgrades needs three shots and a Scatter Tower four. The first Damage upgrade makes that two and three. Foot soldiers have 120 (was 68), because they would have been weaker than light troops otherwise.
  - That each of them does less damage in return, so that they are worth as much as before and three still beat one Stalker. Fights between them and small units therefore take about three times as long, with the same winner.
  - That the first wave of a Waves run has about 120 locals instead of 200, because the four towers that a run can start with no longer hold more. The next ones have about 500, 900 and 1,200 (were 600, 1,000 and 1,300).
  - That fire no longer kills a light local by itself, and that shooters, fire carriers and medics stay as they were.
  - Scripted fights on three maps, towers without upgrades. 500 light locals against 6 Gun and 3 Scatter Towers in the open: before, none got through; now one Town Hall of three falls and the others lose 40 and 78 percent of their health. With two rings of walls (about 115) all three hold. A second wave of 600 against 12 and 4: two of three fall in the open, none with the walls.

### A circle goes down on the fogged map first, and then the Town Hall lands in it
- **Decided by Evan:** the player picks a spot for a circle to go down on over a completely fogged map. When it is down, the area within it is revealed. From there the player places the "civic center" and selects which way its front faces by clicking and dragging. This replaces the look over the map in "The player chooses where the Town Hall lands", and what shows before the landing in "Fog has two levels".
- **Result:** in `main`, for every run, Waves and debug mode included. `CircleScreen` and `LandingScreen`.
- **Unconfirmed:** that "civic center" means the Town Hall. That the circle has the 30 cells the landing zone had, and can go anywhere on the map where all of it fits. That a line shows the border of the map meanwhile, because mist looks the same beyond it, and that there are no clouds. That the locals settle once the circle is down, at least 75 cells from its middle, so that nobody lands beside them by bad luck, and that the same map number therefore gives the same land but not the same settlements. That a starting deposit is added if there is little stone or timber near the middle of the circle. That it can't go down where the Town Hall has fewer than 100 spots to land. That a circle that is down can't be moved. That the count of stone, timber and room leaves out what lies outside the circle. That in Waves all of the map shows after the landing, as before. That a click in the first 0.4 seconds of either step is ignored.

### Cancel and Back are never the same button
- **Decided by Evan:** calling off an action and going back to the previous menu can never be the same button. Each has a button and a place of its own, whether or not the other one shows.
- **Decided by Evan:** Esc never cancels paid work. It drops what is being placed or ordered, then goes back. Only the Cancel button takes back training, upgrades and research. This replaces that Esc does so, in the entry about the controls of Warcraft 3.
- **Result:** in `main`. Until now they shared a place, only one of them showed, and both did whatever came next. This replaces "Demolish and Cancel in a column beside them" in "The interface makes room for the map", as far as Back goes.
- **Unconfirmed:** that Back is a tall arrow along the left edge of the commands (since replaced, see "Tooltips show facts, and the build menu has tabs") and Cancel stays at the bottom right. That letting go of the selection belongs to Back, so Cancel only shows while there is something to call off. That Back leaves what is being placed in the player's hand, and lets training and upgrades go on. That the command buttons are 2 units narrower, and what is selected has 30 units less room.

### Waves are stronger the longer the player waits
- **Decided by Evan:** the power of the first wave goes up with the time that has elapsed in the mission, and all waves are relative to the first.
- **Result:** in `main`. `WavePlan.set_wait`, with `free_wait` and `wait_per_wave` in the files in `resources/wave_data/`. Until now, waiting before the first contact cost nothing.
- **Unconfirmed:** that the time counts until the first settlement is found, because the two minutes after that are the same for everybody. So the preview and the text can show the wave as it will come. That the first 5 minutes are free, and every 8 minutes after that put all waves one wave ahead, half as fast as waves grow once they come. That the kinds of locals come earlier with it, but not the number of settlements. That there is no limit. That the tutorial leaves it out, and the mode Waves has no wait to count. That the box with the mission says so while the player waits.

### The game looks for updates and installs them
- **Decided by Evan:** the game checks for updates by itself when it starts, and if possible installs them for the player.
- **Result:** in `main`, for the first release after 0.3.0. "Releases" in [TECH.md](TECH.md) says how it works, and what later releases must keep. The game goes online for this, which it never did before; the README of the release says so.
- **Unconfirmed:** that it asks before it downloads about 230 MB, and warns that a new version can't always open older saved games. That it restarts by itself in the menu, but never during a run. That pre-releases count, because all releases so far are. That it can be turned off in the settings, and is on at first. That a check that fails says nothing.

### Beating the first settlement only buys a minute
- **Decided by Evan:** it was too lenient that the other locals don't find the player who quickly destroys the settlement they run into. It should just delay the first round by 1 minute.
- **Result:** in `main`. `delay_if_beaten` of a `GameMode`. This replaces that the others send nobody, in "A settlement that is found warns the others, unless it is destroyed first".
- **Unconfirmed:** that "quickly" means before the first wave sets out, two minutes after first contact. That a settlement counts as destroyed once its main halls are gone, because otherwise one house left standing would hold the first wave back for up to 5 minutes. That all others know at once when none of the settlements that were found can send anybody, also after the first wave, but then without a delay. That only the settlement that was found first gives the minute.

### Units go after whoever attacks them
- **Decided by Evan:** a unit that is attacked and isn't actively attacking anything targets its attacker.
- **Result:** in `main`, for every unit that can fight, also those that otherwise never leave their place (Strider, Behemoth, vehicles and squads). Then it goes back to its post.
- **Unconfirmed:** that a unit on a Move order goes on, so that a retreat stays possible, and that Hold and digging in still keep units in their place. That it gives up 5 seconds after the attacker's last hit (`strikes_back_for`), or if the way there is more than twice as long as the straight line. That fire on the ground doesn't count as an attacker. That it goes after the first one who hurt it, and not after each new one.

### Markets can be upgraded to bring in more
- **Decided by Evan:** Markets must be upgradeable to produce more money.
- **Result:** in `main`, as an improvement called Trade with three levels, in the way of "Gathering starts slower and has three levels". "Every further Market brings in less" stays, and counts at every level.
- **Unconfirmed:** that a new Market brings in as much as before, 36 money a minute for the first one, and level 2 makes that 54 and level 3 makes it 72. That level 2 needs level 2 of the Town Hall and level 3 any of its three choices for level 3, so that it follows the way up. That every Market is upgraded on its own, for 120 money, 30 stone and 30 timber, then 200 money, 60 stone and 60 timber, in 20 and 30 seconds, while it goes on earning. That Commerce goes on top. The key T. That the panel now says what a building brings in a minute, with everything counted in, and not what its type does every 5 seconds. That nothing on the building shows its level.

### Alerts sound like weathered alarms
- **Decided by Evan:** "Unit lost" and "Fire breaks out" as Evan shaped them, and that kind of modulation and dirt over all noises of the drone and all alerts, like an unreliable speaker and weathered alarms.
- **Result:** in `main`, in `art/shaper/rounds/`. Rhythms and melodies are as they were.
- **Unconfirmed:** how much of it the other four alerts have, and that their speaker has a loose wire on top (`loose`): the note wavers and cuts out for a moment. That the hiss and the crackle only get a little of it, because Evan found the first drone too much. That fire is 1 dB quieter than before, because Evan turned it down.

### Evan's own guns and blows
- **Decided by Evan:** the claws, slash, maul, mortar and great gun as Evan shaped them on the page of `art/shaper/`, evened out in loudness. The Bolt Gun is the basis for all firearms, more of a crack and a boom than a kettledrum. The Scatter Gun is a more papery Bolt Gun, with two snaps on "1 &" and more shots on "3" and "4".
- **Result:** in `main`. Evan's settings are in `art/shaper/rounds/`. The Rifle, the Cannon, the Spike Rail and the Scatter Gun start from the shaped Bolt Gun. Four beats of the Scatter Gun are 0.7 seconds, the time between two shots of the tower, so one tower keeps the beat. **Its guns were replaced** on 2026-12-30 by "Guns and marches are stacked in the game".
- **Unconfirmed:** what follows from the notes. Evan's Bolt Gun keeps its settings, but its ring at 100 Hz is mostly gone, for a short crack and a boom without a note. That the mortar and the great gun stay as Evan shaped them. That evened out means as loud as the old version of each, plus 1.5 dB for all ten, because Evan turned most of them up.

### A Mortar's shell runs out in a dense crowd
(Its damage of 120 was **replaced** by 60 later that day, see "The Mortar disperses crowds more than it kills".)

- **Decided by Evan:** the Mortar was overpowered: "two mortars and a scatter can hold off almost entire planet regardless of the number of weak enemies". Its damage falls off with how many it hits, so that in a dense patch it only gets a couple, and falls off more steeply. The splash can be wider with that.
- **Result:** in `main`. Two settings of any attack of the player, `blast_edge` and `blast_spent` in the combat tables. Only the Mortar has them. This replaces its splash in "Towers are far stronger than units".
- **Unconfirmed:**
  - Splash 3.5 (was 2.5), a quarter of the damage left at the edge, and 30% less for everybody hit before, from the middle outwards. Whom it was aimed at still takes all 120, so it is as good against a single large local as before.
  - That how far it throws stays as it was, so it still delays a crowd.
  - That the Scatter Tower and the walking buildings keep hurting everybody in their blast alike.
  - In scripted fights in the open, two Mortars and a Scatter Tower without upgrades held waves of 600 and 1,000 before, and now lose to both. With all upgrades at level II they still hold 600, and 1,000 on two of three maps (three of three before), and lose to 1,300 as before. Most of those kills are the Scatter Tower's.

### Evan's drone settings are the defaults
- **Decided by Evan:** what they had set for the drone, "in terms of sound and view", is what everybody starts with.
- **Result:** in `main`. Picture: strength 35%, interference 20%, glow 5%, glass 50%, camera wobble 20%, and the readout on. Sound: microphone 60%, crackle 35%, how often 15%, in a fight 10%, overdrive 70%, hiss 10%. Afterimage and softness stay at 10% and 15%. This replaces the defaults in "The drone feed starts out fainter", "The camera settles like a drone" and "The drone feed crackles".
- **Unconfirmed:** that the volumes of everything, the music and the alerts stay as they were, because they aren't about the drone.

### Evan shapes the sounds in a browser
- **Decided by Evan:** a web tool to shape the game's sounds, whose results are then put into the game in one go. It has to be easy to get around, and changes parameters rather than offering options to choose from.
- **Result:** the page is in `main` under `art/shaper/`. It has every sound but the music, listed by who makes it, with sliders whose numbers can be typed. The game's files are made by the same code as the page, so what Evan hears there is what the game gets.
- **Unconfirmed:** which parameters there are. That a sound's versions, single, many at once and when selected, change together until Evan splits them. That Evan's changes are kept as settings on top of what `art/sounds.py` makes. That music isn't in it.

### Waves runs and uprisings start with a horde, and waves can be called early
- **Decided by Evan:** way more low-level enemies in the waves of uprisings and Waves runs, right from the start, and a way to send a wave early.
- **Result:** in `main` (#71, #72). Light troops come on top of what a wave had, so nothing else gets fewer. This replaces "the first wave stays small" in "The heavy hordes come early", and its sizes and those of "Towers are far stronger than units" for this mode. Exploration and the tutorial keep theirs.
- **Unconfirmed:**
  - 175 more light troops with the first wave, 125 more with each after it, and never more than 700, times the danger of the world. In a Waves run that makes about 200, 600, 1,000 and 1,300 locals in the first four, where it was 27, 300, 570 and 780. The final assault has about 3,300 instead of 2,600. In scripted fights without walls, four towers, which is what the timber at the start pays for, held the first wave, three just about, and two didn't. 16 towers just held the second, where it took about ten before.
  - The button with two red arrows beside the countdown, and F11. That the time before the next wave then runs in full. That a wave can be called once the last of the one before has set out, so that they can overlap. That the final assault asks first. That calling early pays nothing. That Exploration doesn't have it.

## 2026-12-29

### Spear Guards clank less as they march
- **Decided by Evan:** they seemed to make the melee noise the whole time they walk, which "does seem like a lot".
- **Result:** in `main`. It was no blow, but the marching sound of the City-States: bright, hard steps and bronze that rang about seven times a second. Now the steps are low and dull, and shields knock softly about twice a second.
- **Unconfirmed:** how much is left of it, and that the drum is softer too. That the mail and the horses of the Kingdoms stay.

### The drone feed crackles, and the player sets how much
- **Decided by Evan:** the drone feed needs more crackle, with settings to adjust it in the game, so that Evan can find the values that become the defaults.
- **Result:** in `main`. A page "Microphone" in the settings has the loudness of the crackle, how often it snaps, how much more it does in a fight, overdrive and hiss.
- **Status:** the defaults are Evan's since 2026-12-30, see "Evan's drone settings are the defaults".
- **Unconfirmed:** which five things can be set. That the crackle comes and goes, gets thicker from farther away and in a loud battle, and is faint while something is selected. That single shots, blows and explosions are heard while the page is open, because time stands still then.

### A selected unit's own blows stand out
- **Decided by Evan:** a unit's own blows should be "very prominent when we're using their microphone". Evan likes the direction of the melee sounds otherwise. That bass was part of what was missing.
- **Result:** in `main`. In the direct feed, the blows of whoever is selected are 11 decibels louder and those of others 6 quieter, and each hit has a deep end that nobody else's has. They are heard first, and those of others never turn them into the layered sound.
- **Unconfirmed:** both numbers, and how deep it is. That it goes for everybody who is selected and not only for the one that leads, for selected locals too, and that enough blows of a selected army of its own still become layered. That blows a unit takes are not louder.

### Melee clanks and crushes, in time with the attacks
- **Decided by Evan:** melee should be "more metallic clank and crush than the steady drumbeat". Blows should be "synced up to attacks ideally, with the already layered sound only happening once the enemy counts get high". This replaces the thuds in "Blows have weight, and footsteps are dull"; its footsteps stay.
- **Result:** in `main`. Blows are plates that meet, fold and grate, without a low note that falls, which made the drum. The hit is at the very beginning of each sound, which starts as the attack lands. The layered sounds only play when a kind of blow comes many times a second.
- **Unconfirmed:** the sounds. That "high" is counted in blows and not in enemies: 22 a second of one kind for light blows and 12 for heavy ones, from both sides. That the layered sound then takes the place of the single ones and comes at uneven times, about 0.4 seconds apart. That each blow has five versions, and each time a different pitch and loudness.

### Forward Operating Bases are Civic, and get a new name
- **Decided by Evan:** the Forward Operating Base is on the Civic page of the build menu, not Military, "despite the military name". It could be renamed too.
- **Result:** in `main` (#68). This replaces the name and the page in "Building is only possible within a radius". Its id is still `forward_base`, so saved games keep theirs.
- **Unconfirmed:** the name, Pilgrim's Waystation. That it is the ninth building of the page, in the place where the Demolish button is while a building is selected, so that nothing else had to leave the page. The key stays K.

### Blows have weight, and footsteps are dull
- **Decided by Evan:** the melee sounds were "not good right now", and the footsteps of ground units had "too much treble". Asked for right away.
- **Result:** in `main`. Every blow by hand is made anew: a push and a thud first, then a short clank of plate instead of clean, ringing notes, and hardly any hiss. The footsteps of all ground units end around 900 Hz, those of claws around 1,400 Hz. Changes the sounds under "Sound" in [DESIGN.md](DESIGN.md), but not which unit has which.
- **Unconfirmed:** all of the new sounds, and that ringing and hiss are what was wrong with the old ones, because Evan didn't say. That the steps of wheels and thin metal legs count as footsteps too, and those of the giants don't.

### Releases unpack themselves
- **Decided by Evan:** a new release, as a self-extracting archive.
- **Result:** 0.3.0, from the commit 3dcd611. `release/build.sh` puts a part of 7-Zip in front of the archive, and this replaces the zip.
- **Unconfirmed:** that there is no plain zip beside it, and the version number.

### Research is split over a building for each discipline
- **Decided by Evan:** the Laboratory keeps the research about flesh. The Chapel of Trajectories gets the research for towers and the upgrades of units that shoot. The Masons' Cloister gets the strength of walls, elevators, and the economy with the Launch Pad. That some units are locked behind these buildings. The names, which are Claude's suggestions, and that the Laboratory keeps its own.
- **Result:** in `main` (#66). This changes "Each size of unit needs a new step", because Marksmen and Striders now need a building more, and walls are no longer upgraded at the Stone Cutter.
- **Unconfirmed:** which unit needs which building: the Marksman the Chapel, the Breaker the Laboratory (through Grafting, as before) and the Strider the Cloister. That the Strider counts as a unit that shoots. That the second upgrade of those needs Ballistics instead of Grafting. That the levels of damage, speed and range stay at each tower. Counterweights, a new technology that makes elevators 60% faster. All prices, and that both buildings can be built from the start. That Militia only brings units that the player can train. A new lesson in the tutorial for the Chapel, with a little more to start with. The look of both buildings.

### Gathering starts slower and has three levels
The Stone Cutter and the Forestry Station can be upgraded to gather faster. The third level is as fast as gathering was before. Level 2 needs level 2 of the Town Hall, and level 3 needs level 3. (#67)
- **Decided by Evan:** all of the above, and that any of the three choices for level 3 of the Town Hall unlocks level 3.
- **Why:** the current rate of stone and wood felt too fast.
- **Result:** in `main`. It changes the 8 seconds per batch under "Specialized workers gather the resources" to 16 at level 1.
- **Unconfirmed:** that a worker gathers at half the speed at level 1 and at three quarters at level 2, so one beside its deposit brings in about 21, 32 and 42 a minute. That every node is upgraded on its own, for 80 and 160 money and 15 and 25 seconds. That Deep Extraction still goes on top. That clearing dense forest is as fast as before. That nothing on the building shows its level.

### Nothing skips a step of the way up
(Since then with one exception, see "The faction keeps one technology after every world".)
- **Decided by Evan:** no units, upgrades or items that change the stage a game is in. "The ramp is part of the overall experience and offering shortcuts to it hurts the game." The Progenitor goes, and everything like it.
- **Result:** in `main`. Gone are the three projects at the ends of the tech tree (The Progenitor, Orbital Lance and Planetary Charter), which could end a world early and gave a large bonus at once; the doctrine Gunboat Diplomacy, which brought Ballistics along; and the War College, which landed eight fighters with every expedition. This replaces "projects end branches of the tech tree" and the project as another way to win The Cradle in "Destroying every settlement always wins an exploration world".
- **Unconfirmed:** that Evan's rule covers all of these and not only The Progenitor. That The Cradle is now won only by destroying every settlement, without a final assault. That saved campaigns lose a Gunboat Diplomacy or War College they have, without getting anything back, and the world gets its place for infrastructure back. That these stay, because they only make the same steps quicker or cheaper: cargo and the Orbital Dock, Exodus (one more worker), Gene Archive and Technocracy (faster research), Quickening, Levy, and what is found on the map.

### Requests become issues unless Evan wants them done now
- **Decided by Evan:** "assume I want issues created not work done unless I specify that I want it done now".
- **Why:** Evan thinks the game is in a good spot to evaluate.
- **Result:** a rule in [CLAUDE.md](CLAUDE.md).

### TerrorTopia 0.2.0, and a landing page
- **Decided by Evan:** a new release with what changed since 0.1.0, and a GitHub page that introduces the game and has the download.
- **Result:** the [page](https://ergooding.github.io/quadrillions/) and the [release](https://github.com/ergooding/quadrillions/releases), from the commit 3e1d385. "Releases" in [TECH.md](TECH.md) says how both work.
- **Unconfirmed:** the look and the words of the page, which units and pictures it shows, and that it says nothing about who made it.

### Everybody who fights has a size, measured in Gun Towers
Health and damage follow from a size and a job instead of being set one by one. "Sizes" in [DESIGN.md](DESIGN.md) has the table. This changes the numbers of the first balance pass below, and with them "Combat numbers are in tables of their own".
- **Decided by Evan:** the sizes, from a hundredth of a tower to ten towers, and that specializations go on top. That health and damage follow from how long a group takes to bring down a tower. That prices grow with the size. That the weakest local needs to be three to beat the weakest of the player's units. That everybody can damage a wall, but only large to huge and huge ones, and some specializations, can break one alone.
- **Decided by Evan:** a lone attacker wears a wall down to a tenth of its health but no further.
- **Result:** in `main`. `sizes.csv` and `jobs.csv` in [resources/combat](resources/combat/README.md) make the numbers. Waves are measured in towers as well, and are about as hard for the same towers as before.
- **Unconfirmed:** the job of each type and its time to bring down a tower (60 to 300 seconds). That a second attacker counts if it hit the wall within four seconds. That war machines, fire carriers and the Breaker break walls alone. That buildings have four times the health, and settlements kept theirs, so that early troops can still take one. All prices, and that the Town Hall and Markets bring in about half as much money. That fire carriers and medics take up twice their worth in a wave.

### Six types of damage, and armor against each
"Armor and damage" in [DESIGN.md](DESIGN.md) has the table. This replaces armor as a number that is taken off every hit, and answers what "Combat numbers are in tables of their own" left open.
- **Decided by Evan:** ballistic generic, piercing and explosive; melee slash, crush and pierce. Slash and pierce exclude each other, and crush stands alone or goes with either. That a weapon with two types inflicts both.
- **Decided by Evan:** armor is light, medium or heavy after the size, unless a specialization changes that, and has values against each type of damage. It also says how much room somebody takes and how firmly they hold it: light squeezes past everything, heavy makes barriers that shape crowds.
- **Decided by Evan:** fire, ice and other elements will be a layer on top, later.
- **Result:** in `main`. Piercing is an upgrade of the Gun Tower.
- **Unconfirmed:** all shares in `armor.csv`. That a weapon with two types does half of its damage in each. That a small spear pierces: Evan wrote "crush", which looked like a slip. That Piercing needs Ballistics. That a Breaker closes one cell, holds four locals and leaves its place for those who come near, and that its maul sweeps. That heavy locals don't shape their own crowd.

### Each size of unit needs a new step, and unused units are set aside
- **Decided by Evan:** both, because the first Laboratory with Grafting already gave the player enough to withstand and attack anything, and not all units felt useful.
- **Result:** in `main`. Barracks, Grafting, Town Hall II with the Factory, Musculature, Town Hall III with Symbiosis, Apotheosis. The ten units that Evan never trained in two recorded missions can't be trained (`is_retired`). This changes "each group has its building": the Barracks trains Breakers, which close the way, and the Factory only the Strider.
- **Unconfirmed:** which step each unit needs. Apotheosis, a new technology, and that only one last form of the Juggernaut can stand at a time. That Militia and the War College bring Stalkers and Marksmen instead of Maulers. That the tutorial teaches the Laboratory, Grafting and Breakers instead of the Factory and Maulers.

### The mist is a soft cutaway that follows the view
The edge of the known land was jagged and the map looked like a disc floating in fog, whose steps were hard to look at. This changes "Unexplored land lies in mist, under a sky".
- **Decided by Evan:** a soft cutaway driven by the view cone. After seeing the first version, to soften it further and to lower the horizon of the sky. That there is no step in height from the map to what is beyond it: "unexplored should look the same as inaccessible until you hit the map edge" (replaced since: see "The land beyond the map is slightly darker fog"). Then Evan called it close to perfect and marked what was left: far cliffs that ended abruptly, hard diamonds in the clouds, and a spot in the plain sky near the horizon. That the mist may veil the outermost few cells of explored land, because a soft edge would otherwise show land nobody has explored. That the border of the map fades the same way, although that always veils its outermost cells.
- **Result:** in `main` ([#64](https://github.com/ergooding/quadrillions/issues/64)).
- **Unconfirmed:** that the opening is around the middle of the view and gets narrower towards the sides of the window and from farther away. That mist covers 9 to 18 cells of ground, trees and rocks in a long, thin end, but hardly any of units and buildings, so that nobody is overlooked. That far land sinks into haze seen from low down, up to four fifths, but not seen from above, and also fades on the screen beside hidden land. That the mark in the plain sky meant the edges of its blue bands, so the blue has none now, and that the dark of rain clouds has no steps, although clouds keep their hard outlines. That the mist is smooth now, in one color far away and lighter from above, although the clouds still have hard edges. That it draws back over 0.7 seconds, also while paused. A soft edge for the dark over what is out of sight as well. That mist covers a quarter as many cells at the border of the map, doesn't rise in front of the sky there, and is only there in modes with fog.

### Unexplored land lies in mist, under a sky
Seen from low down, the world ends in a sky with the clouds of the weather, and mist covers the land that was never explored. This changes how "Fog has two levels" looks, not what shows.
- **Why:** Evan looked across the map from close to the ground, where the rain vanished against black, and asked for a skybox and for fog of war over undiscovered land that would otherwise be visible.
- **Decided by Evan:** that the mist dissolves smoothly into the sky at the edge of the visible area. The first version ended in a hard edge.
- **Result:** in `main`. The dark band that Evan saw on wet ground from there is gone too: the outlines took it for a model.
- **Unconfirmed:** that the mist is nearly black from above and gray from the side, and drifts with the wind. That mist also lies around the map, in every mode. That rain only falls where the land was explored, and is faint where nobody is now. All colors.

### Tasks, details and the quartermaster's comments are separate
The first notes of the tutorial had all of it in one box. This changes "The first world of a campaign can be a tutorial".
- **Decided by Evan:** that the quartermaster talks through a reusable comms panel, with less text, in chunks one after the other, because the first texts were wordy and read like a language model. That directions are goals of the mission, and the task at hand is a few words over the map with an arrow to the place in the menu. Evan likes the tone of the quartermaster and the picture. Evan agreed to two or three lines per step with one joke at most, that lines go by without stopping the game, that the last ones can be read again, and that the stories in the Handbook stay as they are until the new style has proven itself.
- **Result:** in `main`. "The tutorial" in [DESIGN.md](DESIGN.md) describes it, and "Comms lines" in [scripts/help/CLAUDE.md](scripts/help/CLAUDE.md) how to write for it.
- **Unconfirmed:** each of the lines. How long they stay, and that the next lesson waits for the quartermaster to finish. That the arrow goes away while the thing is being placed, built or trained, and points at the building on the map if a unit is to be trained, with a frame and its name, or from the edge if it is out of view. That "End the lessons" is in the menu.

### TerrorTopia 0.1.0 is on GitHub
- **Decided by Evan:** to publish a release with what the game has now, for everybody. This replaces "not to publish it on GitHub yet" in "A version for friends, called Quadrillions".
- **Result:** a [release](https://github.com/ergooding/quadrillions/releases) for Windows, from the commit with the tutorial (097ea7d), before the combat numbers are balanced again.
- **Unconfirmed:** that it is marked as a pre-release, and its description.

### The first world of a campaign can be a tutorial
A box called "New to TerrorTopia?" in the window for a new campaign decides whether the first world is a tutorial.
- **Decided by Evan:** the tutorial world, that a box to tick decides about it for each campaign, and that the quartermaster describes how to do things and what the goals are.
- **Result:** in `main`. "The tutorial" in [DESIGN.md](DESIGN.md) describes it. A lost lesson is an exception to "a lost expedition costs a charter".
- **Unconfirmed:** that the box starts ticked only for players without a campaign. That the tutorial takes the place of a world in the outer ring, and has to be captured before the others can be reached. That losing it costs no charter. The fifteen steps, and all of their texts. That each note has the quartermaster's words and a plain line with the keys below. That a note says in which direction the locals live, though the fog hides them. That the button to press blinks. How easy the world is: one settlement, locals at 45% strength, waves that grow about a third as fast and come every five minutes, and 280 organic material at the start. The name Novitiate, and the picture of the quartermaster.

### Giants wade through shallow water
- **Decided by Evan:** that giants can walk through water that is 2 units high, after a map where a lake got in the way of routing them. This changes "Units have four ways to move", where nobody crosses lakes.
- **Result:** in `main`.
- **Unconfirmed:** that "2 units high" means up to 2 deep, and that water gets one deeper with every cell from the shore, as maps had no depths. That the Strider counts as a giant, and walking buildings don't. That wading goes at 60% of the speed, that they can fight in water but stop on the shore, and that planning shows deep water darker.

### Destroying every settlement always wins an exploration world
This also counts on The Cradle, and whatever else the mission asks for. Claim, whose only goal was to finish a project, is gone.
- **Decided by Evan:** both. Evan noticed that Claim was never discussed and didn't seem to have a working win condition. Shipping resources and the project on The Cradle stay as another way to win (the project is gone since "Nothing skips a step of the way up"). This changes "New worlds are explored, and held worlds can rise up and be lost", where finishing a project was a goal of other worlds too.
- **Result:** in `main`. The box with the mission shows both ways. A saved run of Claim goes on, and can be won either way.
- **Unconfirmed:** that worlds which offered Claim offer the other missions they had. An unplayed world in a saved campaign can get another mission by that.

### Combat numbers are in tables of their own
- **Decided by Evan:** that health, armor, damage, blast radius and the like are in their own config files, so that they are easy to tune and ratios for the balance can be worked out.
- **Result:** in `main`: four tables in [resources/combat](resources/combat/README.md). All numbers are the same as before.
- **Unconfirmed:** CSV tables with a row per type, rather than a file per type, so that types can be compared and Excel opens them. That speed, healing, stomps and shields are in them too, and upgrades, prices and waves are not. That a change counts from the next run on, and that a mistake in a table is shown in red when a run starts.
- **Open:** damage types. Answered by "Six types of damage, and armor against each".

### The game is called TerrorTopia
- **Decided by Evan:** TerrorTopia, "for the time being". This replaces the name in "A version for friends, called Quadrillions".
- **Result:** in `main`: the window, the main menu, the release and its README, and the documentation.
- **Unconfirmed:** that saved games stay in the folders with the older names, so that nobody loses any. That the repository and the files of the C++ library keep the name Quadrillions.

### A version for friends, called Quadrillions
- **Decided by Evan:** that there is a release version to share with friends.
- **Decided by Evan:** not to publish it on GitHub yet. Evan sends the zip to friends.
- **Result:** `release/build.sh` makes a zip for Windows, see "Releases" in [TECH.md](TECH.md). The window and the program are called Quadrillions instead of "Billions Clone", and have an icon.
- **Unconfirmed:** the icon (the toothed mouth of the cult's god in a steel plate). Windows only. Version 0.1.0. That debug mode stays in the menu. That it keeps its saved games in a folder of its own, apart from those of the game that runs from the source.

### The camera wobble belongs to the drone feed
- **Decided by Evan:** that the wobble is a setting of the drone feed.
- **Result:** in `main`. It is on that page of the settings.
- **Unconfirmed:** that turning the drone feed off, also with F3, stops the wobble and the rattling. Strength doesn't change it.

### Big explosions rattle the camera
An explosion shoves the drone away from it, and it rattles until it has settled.
- **Decided by Evan:** that big booms rattle the drone camera a bit.
- **Result:** in `main`, as part of "Camera wobble", so 0 turns it off.
- **Unconfirmed:** what counts as big: a Mortar gives a light knock, a Martyr or a Worldbreaker the full one, and small bursts nothing. That it gets weaker the further the camera is, and that many at once don't push harder than the strongest. That a giant that falls down counts too.

### Melee units pass ranged ones when a group turns
- **Decided by Evan:** that when units who fight hand to hand have to get through ranged ones on a group move, such as after turning around, the ranged ones try to get out of their way and they try to use the open space. That they go faster than the ranged ones, if they can, until the usual spacing is reached again. This is an exception to going as slow as the slowest, under "Groups stay together on the way".
- **Result:** in `main`.
- **Unconfirmed:** that it goes for all rows of the formation, so those who shoot also pass those who can't fight. That those in the way slow down to a quarter meanwhile. That whoever has arrived already stays where it is, and the others go around it. How early they step aside (6 cells) and how fast (60% of their speed).

### The menu has music
- **Decided by Evan:** "we also need menu music".
- **Result:** in `main`. An original piece, "Far from home".
- **Unconfirmed:** the piece, which takes up the chords and the melody of the battle music slowly and without drums. That the campaign map has it too, and that it fades out within 2.5 seconds when a run begins.

### Guns and explosions boom in the direct feed
- **Decided by Evan:** the difference between the sound with nothing selected and with something selected should be greater: deep booms and percussive cracks from guns and explosives when selected, and the tinny, descriptive sounds of before when not.
- **Result:** in `main`. Every gun and explosion has a second sound that only the direct feed plays.
- **Unconfirmed:** that the direct feed reaches 14 cells instead of 9, so that it takes in more of the fight, and that arrows, slings, spit and blows by hand stay as they were.

### The giants' steps are lower, and simpler in numbers
- **Decided by Evan:** the sounds of the giants were "a bit too squeaky" and "a little obnoxious when you have a lot of them".
- **Result:** in `main`. The motor is more than an octave lower, without its high overtones.
- **Unconfirmed:** that from three walking giants on only their feet are heard, at most two at a time.

### Selected units are heard as they walk
- **Decided by Evan:** smaller units do have movement noises while they are selected, driven by the members of the group, so that moving a whole army sounds like a cacophony. This replaces that nothing smaller than a giant makes any, in the entry below.
- **Result:** in `main`. Six kinds of steps, one for every few types of unit.
- **Decided by Evan, after playing it:** the skittering of the Stalker is cool, but was a little too loud when selected. It is 5 decibels quieter, also for the Revenant and the Lure, who share it.
- **Unconfirmed:** that they are only heard while the units walk and not while they stand, that everybody in a squad takes steps of their own, which types share a sound, and that locals stay silent as they walk when one is selected.

### Music follows the fight, and only giants make a noise as they move
- **Decided by Evan:** music "somewhere between our current sounds and the starcraft 1 soundtrack for inspiration". After a sample: "i love the music approach and am very on board with it".
- **Decided by Evan:** nothing smaller than one of the giants makes movement noises, and the giants sound more like RoboCop when he moves around. The noise that played while a unit was selected ("boom ssshk") was confusing. This replaces the sounds of their own that selected units and locals had in the direct feed.
- **Result:** in `main`. One original piece in four layers, "Standing watch", which goes from calm over watchful to battle. The Behemoth, the Strider and walking buildings have servo steps, heard only while they walk. "Sound" in [DESIGN.md](DESIGN.md) describes both.
- **Unconfirmed:** that walking buildings count as giants, that these steps are also heard when nothing is selected, and that a selected building that stands still keeps a quiet hum, now without a beat. When the mood changes, how loud the music is, that it doesn't go through the drone's microphone, gives way to alerts and is muffled while paused.

### The drone is quieter, and units, towers and locals sound like what they are
- **Decided by Evan:** after hearing the first version, "the drone sounds are a little much", and some of it should feel more specific to the units involved. The direction stays: "i love the direction".
- **Result:** in `main`. The hum of the rotors is gone, the hiss is about 18 decibels quieter, and the microphone distorts less and lets more through. Shots, blows by hand, deaths and the direct feed differ by who is involved, and a crowd by its civilization. "Sound" in [DESIGN.md](DESIGN.md) describes it.
- **Unconfirmed:** that "drone sounds" means the hum, the hiss and the tinny microphone, by how much each is less, which types share a set of sounds, and all of the sounds, which are still stand-ins.

### Buildings can be turned, and show their front
While a building is being placed, Q and E rotate it, and the player gets a good way to tell what its intended front is.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. "Planning and building" in [DESIGN.md](DESIGN.md) says how it works.
- **Unconfirmed:** that E turns with the clock and Q against it, by quarters, and that the direction stays for the next building. That Q and E keep their meaning for walls, which look the same from everywhere. The white arrow and the word "Front", that the building itself shows while it is placed instead of a green block, and that the arrow also shows on a selected building, unless that shoots or walks. That the front is where the flag starts, so that units come out there. That an elevator can't be turned, because it always has the cliff behind it, and that a building that walked stays the way it went.

### Dragging while placing chooses which way a building faces
Click, hold and drag while building selects the orientation.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`, next to Q and E. "Turning" in [DESIGN.md](DESIGN.md) says how it works.
- **Unconfirmed:** that the building stays where the button went down and its front turns to the cursor, that this takes a drag of one and a half cells, that a building is therefore placed when the button is let go and no longer when it goes down, and that a right click or Esc during the drag gives it up without placing.

### The battle is heard through the drone's microphone
Sound has to portray the chaos and destruction of a great many at once, and still be legible.
- **Decided by Evan:** a tinny drone microphone that depends on distance: the further out the camera is, the more details are lost to it. Clicking on something gives a direct feed of the sound from its perspective.
- **Agreed by Evan:** crowds as a few sounds that grow with their size, a limited number of single sounds of which the closest and heaviest win, alerts that always get through, and everything muffled while paused.
- **Result:** a first version in `main`, with stand-in sounds. "Sound" in [DESIGN.md](DESIGN.md) describes it.
- **Unconfirmed:** all sounds and numbers. That the direct feed lasts as long as something is selected, and with several selected is that of the one that leads. Which things have an alert. That what the fog hides isn't heard. That the volume starts at 70%. That the settings have pages now, because they no longer fit on one.

### Built issues are closed, and what is left moves to new ones
- **Decided by Evan:** "anything that points to a future state should be moved to a new issue but anything else that's been implemented can be closed".
- **Why:** Evan is generally very happy with things as they are, and thinks it is a good spot to continue iterating.
- **Result:** 21 issues are closed. What was left in them is in #48 (balance), #49 (large swarms on a real PC) and #50 (held worlds).
- **Unconfirmed:** that this also applies to issues from now on. That picks marked **Unconfirmed** in this file stay so, because Evan spoke about the whole and not about each of them. Sound (#51) and a version to download (#52) are an agent's suggestions.

### The roadmap says where the game stands
- **Decided by Evan:** that the documentation and the progress reporting in the repository are brought up to date.
- **Result:** in `main`. [ROADMAP.md](ROADMAP.md) has the state of each part and what is left, instead of the milestones from before the first prototype. The goals and the stand-in art of the first prototype are gone from `DESIGN.md`.
- **Unconfirmed:** that the roadmap has this job, and the order of what comes next in it.

### A layout for ultrawide screens
The panels were in opposite corners and grew with the height of the screen.
- **Decided by Evan:** the large minimap in the corner, out of three mock-ups. The others were everything in the middle, and one column at the side. After trying it: the commands pinned to the right side and what is selected in the middle, instead of both in the middle.
- **Result:** in `main`. Normal widescreens stay as they were.
- **Unconfirmed:** that it starts at twice as wide as high. That the interface there is as large as with 1080 lines, but at least 75% of what it was, and that the interface size in the settings comes on top of that.

### Escape opens the menu
- **Decided by Evan:** Esc opens the menu.
- **Result:** in `main`.
- **Unconfirmed:** that it only does so once there is nothing to step back from. While something is being placed, ordered or selected, Esc still calls that off first, as before.

### The interface makes room for the map
With nothing selected, the map now has about 80% of the window instead of 60%, and about 70% with a selection.
- **Decided by Evan:** a cleanup of the interface into a more cohesive version of what there was, with a lot of visibility, because the map will be expanded. That it goes into `main` right away, to try it out.
- **Result:** in `main`. "What is on the screen" in [DESIGN.md](DESIGN.md) describes it.
- **Unconfirmed:** the layout. That the console is lower, with the commands in two rows, and Demolish and Cancel in a column beside them (Back has a place of its own since 2026-12-30, see "Cancel and Back are never the same button"). That the panel of what is selected is gone while nothing is, and the list of keys that was there is in the menu. That the wave, the health of the Town Hall and the pause button are in the top bar. That one Menu button replaces Settings, Save/Load and the box with the map number that came up with every pause. Thinner frames, larger titles of windows, and dark sheets without a frame for tooltips and the mission. Smaller letters for descriptions and the mission. That the interface size can be set from 100% down to 60%, and starts at 100%.

### Towers are far stronger than units, and waves come further apart
Towers and units have different jobs. Units fight each other for longer, on excursions between the waves. Only towers can deal with a large surge.
- **Decided by Evan:** a huge difference in power between towers and units, more time between waves to allow for excursions, more drawn out fights between units, and that large surges can only be dealt with by towers, or withstood by certain vehicles and groups of units.
- **Result:** a first pass in `main`. In scripted fights the same sides win about as often as before, but take two to three times as long. Nine towers stop a fourth wave that breaks an army of twelve squads and vehicles.
- **Unconfirmed:** all numbers.
  - Natives have three times the health and do the same damage as before.
  - Gun Tower 30 damage (was 5). Scatter Tower 10 (was 3.5), with a splash of 2 (was 1.6). Mortar 120 (was 20), with a splash of 2.5 (was 2). The Town Hall's own gun as a Citadel 70 (was 14).
  - Units that stand alone have about three times the health. Squads and vehicles have between 1.2 and 2.7 times as much, because walls must stay stronger. To make up for it, armor takes 2 off every hit on Bulwarks and 1 on Maulers, and Maulers do 7 damage (was 5).
  - What bursts or stomps, and walking buildings, do three times the damage, which only keeps up with the natives. Fire does about twice as much.
  - 120 seconds before the first wave (was 60), 240 between waves (was 120) and 300 before the final assault (was 180). This replaces the times in "More time between waves". Waves grow by a third more, because the player has more time to build: about 240, 630 and 1,100 natives in the second, fourth and sixth, where it was 190, 480 and 860. This replaces the sizes in "The heavy hordes come early". For Waves runs and uprisings the sizes were changed again on 2026-12-30, see "Waves runs and uprisings start with a horde, and waves can be called early".
  - Guards come out of a settlement every 45 seconds (was 18), because each lasts longer.

### The load menu starts with the last quicksave and the last system save
They stand side by side at the top of the saved games, each with its own button to load it.
- **Decided by Evan:** that saves are split between "last quicksave" and "last system save" in an obvious way.
- **Result:** in `main`, in a run, in the main menu and at the end of a run.
- **Unconfirmed:** that a system save is any that the game makes by itself, so an autosave or the one from leaving, whichever is newer. That the player's own saves come below, and older system saves last. That these two have no button to delete them.

### The camera settles like a drone
Each time the camera has moved, it swings a little until it is still.
- **Decided by Evan:** the wobble, like a drone settling in a spot, and that it can be configured.
- **Result:** in `main`, as "Camera wobble" in the settings. 0 turns it off.
- **Unconfirmed:** that it starts at 30%, and is there without the drone feed too (replaced by "The camera wobble belongs to the drone feed"). That it takes about a second to settle, and that turning and zooming cause it too. That it doesn't drift while nothing moves, and doesn't start while the player drags the ground along with the mouse, only when they let go, by how fast they dragged just before.

### The enemies are called locals
Everything a player reads says "locals" instead of "natives", such as "No locals alerted".
- **Decided by Evan:** the word. Evan hates the term "natives", and the new one must read well in short messages.
- **Result:** messages, tooltips, the Handbook, `DESIGN.md` and the README, and a rule in [scripts/help/CLAUDE.md](scripts/help/CLAUDE.md#words). Older entries here keep the old word.
- **Unconfirmed:** that code, data ids and notes for developers keep `native`.

### No more grey boxes between towers
Towers that touch at a corner already close up with a piece of wall, but the grey post from before that was still drawn on top, as high as the towers.
- **Decided by Evan:** nothing about the look; Evan asked why the boxes were there.
- **Unconfirmed:** that corners between other buildings keep a post, since they are closed to locals. It is now a thin post of the wall instead of a grey box, and never higher than a wall.

### The Mortar stands above a wall
Its turret, its upgrades and its shells are on a turning deck above the crest of a wall, and its barrel is steeper.
- **Decided by Evan:** to rework it, because in a wall it looked strange and lost a lot of its detail.
- **Why it did:** its turret began at a third of the height of a wall, which swallowed it. And its barrel pointed straight at the camera, so that one mostly saw a hole.
- **Result:** in `main`. Only the looks: what it reaches and hits is as before. It replaces "That the Mortar stays low" below.
- **Unconfirmed:** that it is now about as tall as the other towers, and that it is blue, so that each tower has one color.

### Upgrades of towers show what they do
Each upgrade adds something that does the job it is bought for, instead of only more flesh and bone.
- **Decided by Evan:** that the upgrades get "the same treatment" as the movements of units and buildings, "so they make a bit more visual sense".
- **Result:** the Gun Tower, the Scatter Tower and the Mortar. It replaces the teeth, muscles and horns of before.
- **Unconfirmed:** what each of them shows. Damage: a wider barrel, a mouth around it, and a throat that shoots along, and the shots, flashes and hits get bigger too. Speed: an arm that loads it, a second one, and a heart that drives them. Range: one more eye on a stalk per level, and a longer barrel. Fire: a flame that burns at its mouth and flares up with every shot.

### A video record of the game's progress
- **Decided by Evan:** to keep a small video record of incremental progress throughout.
- **Result:** in `main`. [docs/progress](docs/progress/README.md) has the clips, from the first prototype on, and a script that films any commit.
- **Unconfirmed:** that every clip shows the same scene, eight seconds long and under 2 MB. Which versions were picked. That agents add a clip when the game looks or plays visibly different, at most one a day.

### Every gain floats up over its source
Whenever the player gets a resource, the amount floats up from where it comes from.
- **Decided by Evan:** that gathering should be more visibly obvious, that any increase of a resource shows, similar to what kills yield, and that it floats over the source.
- **Result:** in `main`, for gathered batches, the income of buildings, finds, felled trees, shipments from orbit, orders that yield something, supplies, and costs that are given back. Finds and felled trees no longer share the faint counters under "What is gained adds up in faint counters", which now only has kills.
- **Unconfirmed:** that the source of a gathered batch is the node it is brought to, since that is when it counts, and not the rock or tree. That gains are fully opaque and rise for 2 seconds, unlike the loot of kills, which stays a faint counter in place. That what one building gives within 0.75 seconds shows as one number. That costs given back and new supplies show too.

### Units and natives can catch fire
One by one, also within a squad. They burn on after they have left the fire.
- **Decided by Evan:** that individual units can be set on fire, that it shows on them, and that the flames do damage.
- **Result:** in `main`, and saved with the run.
- **Unconfirmed:** that natives burn too, not only the player's units. That they catch fire from a fire they stand in and from hits that start fires, and only from those of the other side. That it lasts about 6 seconds, less in rain, and does 3 damage per second and 1.5% of full health, past armor. That flesh catches fire more easily than before (0.5 instead of 0.15, which nothing used). That what is made of metal never burns, which spares Striders, heavy natives and their leaders. That whoever burns goes on with what they were doing, and doesn't set others or trees on fire, so that firebreaks hold.

### Queues of 12 at the Barracks
- **Decided by Evan:** a Barracks can queue 12 units at once.
- **Result:** in `main`. The size is a setting of `TrainAbility`. The buttons of the queue are narrower, so that 12 fit in one row, with the progress below them.
- **Unconfirmed:** that the Factory holds 12 too, and that the Town Hall, Stone Cutter and Forestry Station stay at five.

### The game is told by a quartermaster
One narrator, a devout, overworked quartermaster of the cult who finds all of it completely normal. So grim faith, body horror and absurd jokes land in the same sentences instead of taking turns.
- **Decided by Evan:** the voice, by the stories of the Mauler and the Mender, and that it is part of the instructions for how to write for the game.
- **Result:** all stories of units and natives are written this way, and "The voice" in [scripts/help/CLAUDE.md](scripts/help/CLAUDE.md) says how. It replaces the first texts, in which the cult was only cheerful.
- **Unconfirmed:** the rules drawn from the example. That what explains the game stays plain, so that nobody has to decode a joke to learn a rule. That the narrator admires the natives, and that the same people come back in each other's stories.

### Every unit and native has a story in the Handbook
A few sentences about who they are and where they come from, in their article under F1.
- **Decided by Evan:** that these stories show in the game, and that they fit well in the F1 window for the units.
- **Result:** all 17 units of the player and all 21 natives have one.
- **Unconfirmed:** each of the texts but those of the Mauler and the Mender. That buildings have none.

### The settings start out as Evan has them
- **Decided by Evan:** the drone feed is on at 20% strength, 15% interference, 35% glow, 10% afterimage, 15% softness and 70% glass, without the camera readout, and only over the world, not the interface. The other settings keep the defaults they had.
- **Result:** in `main`.

### The end of a mission shows stats
The screen at the end of a run shows how long it took, when the first contact was, how many units were trained and lost, and when each settlement was destroyed.
- **Decided by Evan:** basic stats when a mission is done, such as the time to first contact, the time to the destruction of each settlement, units trained and killed, and the overall time.
- **Result:** in `main`. They are saved with the run.
- **Unconfirmed:** that "units killed" shows both the player's units that were lost and the natives that were killed. That each settlement has the time it was found, the time it was destroyed and the difference. That paused time doesn't count. That "trained" leaves out units that come for free, while "lost" counts them. That a lost mission shows the stats too, and Waves leaves out what was found, because everything is known there.

### Policies and doctrines deepen over time
For doctrines this was replaced by "Doctrines are strange rules, not percentages".

This is what makes the small bonuses add up over a run.
- **Decided by Evan:** that a policy gains a small step every few minutes in force and loses them when it is taken back, and that a doctrine can be picked again to strengthen it. The other options were to pick one of three small bonuses regularly, or to only have smaller numbers.
- **Result:** in `main`. "Government" and "Campaign" in [DESIGN.md](DESIGN.md) say how it works.
- **Unconfirmed:** that only what they give grows, and what they take stays the same. For policies, a step every 3 minutes and five steps, each worth half of the first, so that the gain is three times as big after 12 minutes. That a policy which is taken back and issued again before time goes on keeps its steps, so that a wrong click costs nothing. That a message tells of every step. For doctrines, at most three picks, each worth as much as the first, with names like "Free Trade II". That Gunboat Diplomacy can only be picked once, because nothing it gives can grow.

### Policies and doctrines are small bonuses
For doctrines this was replaced by "Doctrines are strange rules, not percentages".

Each one changes a few percent. What is significant is what they add up to over a run.
- **Decided by Evan:** that they were all big swings, and should be small, incremental bonuses instead.
- **Result:** the numbers are in `main`, at about a quarter of what they were. What makes them add up is in "Policies and doctrines deepen over time" above.
- **Unconfirmed:** all numbers. Gains are 5 to 10% and losses 4 to 5%. Levy brings 40 money instead of 150, and Militia saves the timber of a squad of Maulers and the time to train it, instead of well over half of its price. That technologies, the upgrades of units and towers, and infrastructure keep their size. That supplies are rounded to the nearest whole, and that fractions of organic material from kills are saved up, because small bonuses would otherwise do nothing.

### Units and towers count their own kills
Every unit and every tower keeps count of the natives it has killed.
- **Decided by Evan:** that individual units and towers track their own kills.
- **Result:** in `main`. The number stands among the stats of whatever is selected, and is saved with the run.
- **Unconfirmed:** that a squad counts as one unit, and a selected group shows the sum. That a tower keeps its number through upgrades, and when its removal is undone. That native buildings don't count, as in the number of all kills, and that nobody gets those who die in a fire.

### The campaign starts small and gets harder
The first couple of worlds have 1 to 3 native settlements, and the natives get stronger the further the player moves through the campaign.
- **Decided by Evan:** that five settlements are a lot, that the first couple of worlds should have 1 to 3, and that the difficulty ramps up through the campaign.
- **Result:** in `main`. It changes three to five settlements per map, in "Waves come from native settlements", for the campaign.
- **Unconfirmed:** 1 or 2 settlements in the outer ring, 2 or 3 in the second, 3 or 4 in the third, 4 or 5 in the fourth and 5 on The Cradle. That the outer ring has natives at 64% strength instead of 80%, and each ring adds 30 points instead of 26, so that The Cradle stays as it was. That the sector shows the number of settlements. That a single run outside the campaign still has three to five.

### A settlement that is found warns the others, unless it is destroyed first
(Changed on 2026-12-30: destroying it only delays the first wave. See "Beating the first settlement only buys a minute".)
In Exploration, first contact starts a second countdown. When it runs out, all settlements know about the player and waves can come from any of them. If the settlement that was found is destroyed before that, the others send nobody until the player finds one of them. This replaces that later waves come from settlements that weren't found, in the entry about first contact below.
- **Decided by Evan:** all of that.
- **Result:** in `main`. A loaded game also no longer forgets that the natives were found already.
- **Unconfirmed:** 5 minutes for the countdown, beside the 60 seconds to the first wave. That "destroyed" means every building. That whoever is found in the meantime sends natives too, and has to be destroyed as well, without more time on the countdown. That finding the next settlement starts both countdowns again, while the waves go on from the size they had. That the countdown shows in the box with the mission. That starting a project still tells all of them.

### Movements show what somebody or something does
What moves tells a story that ends in its job, with moments of rest in between, instead of swaying all the time. Buildings run while they have something to do and stand still otherwise.
- **Decided by Evan (2026-12-29):** the woodcutter cuts with a horizontal slice, not a vertical chop.
- **Why:** Evan finds most animations "kinda nonsensical undulations", fun and more effective than expected, but wants to see more purposeful ones. Remodeling is fine for it.
- **Decided by Evan:** to go this way for units and for buildings, after seeing clips of the Mauler, the Spitter, the worker, the Stone Cutter, the Gun Tower and the Town Hall.
- **Result:** all units, all natives and all buildings of the player are in `main`. The eight buildings that only had a stand-in got models of their own: the Barracks dunks a recruit into a vat, the Factory puts a driver on wheels, the Laboratory shocks a specimen, the Habitat waters and mows its field, the Market weighs goods against coins, the Forestry Station saws, the Forward Operating Base looks around, and the rocket of the Launch Pad is gone for as long as a shipment is under way. Units no longer rise and sink, and their flesh no longer ripples; that of buildings still does, as in "The style leans into gross body horror".
- **Unconfirmed:** what each of them does, and how the eight new buildings look. That the Habitat, the Market and the Forward Operating Base work all the time, because they always earn or watch something. That a unit fills the whole time between two blows with what it does with its catch and how it winds up. That the Stone Cutter saws two rocks for every batch a Quarrier brings, and that its first model looks like it does. That a tower without a target looks to one side and then to the other, and that the dish of the Town Hall turns in steps.

## 2026-12-28

### Fights are recorded, to balance them together
Every run writes down who hurt whom and where, who was where on what ground, and what was built, lost and in stock.
- **Decided by Evan:** to collect combat data with positions, so that rounds and how they felt can be talked about and balanced. It has to be able to run all the time without filling the hard drive.
- **Result:** in `main`. Records take at most 100 MB, and the oldest go first. The records of the frame times got a limit in bytes too.
- **Unconfirmed:** the 100 MB, that it is on by default with a switch in the settings, that natives are counted per square of two by two cells every second of a fight instead of followed one by one, and that runs under a minute without a fight aren't kept.

### Single units show their stats as tiles too
Damage, attacks a second, range, speed, armor, healing and so on each have a tile, like for a tower.
- **Decided by Evan:** to give single units the same tiles as towers.
- **Result:** in `main`, also for walking buildings such as the Juggernaut.
- **Unconfirmed:** which stats there are. That upgrades of the type are lamps behind the name. That the numbers count shortages, in red. That those who fight hand to hand have no range. That the description is a tooltip of the portrait when the tiles leave no room for it.

### The stats of a tower are tiles
Damage, speed, range and fire each have a tile with an icon, a large number and lamps for the upgrade levels, instead of a line of text.
- **Decided by Evan:** that how a tower shows its stats needed serious improvement.
- **Result:** in `main`, for every type with such upgrades.
- **Unconfirmed:** the layout. That speed is shots a second rather than the seconds between them, so that more is better everywhere. That the damage counts what research and policies add. That kills and the target stand above the tiles, and the description only shows while placing.

### What is selected shows as icons, like in Warcraft 3
A selection of several things is rows of icons with their health instead of a list in words, and the player hops between its subgroups.
- **Decided by Evan:** to go towards Warcraft 3 and They Are Billions, that hopping between subgroups is important, and the look, after seeing pictures of a trial.
- **Result:** in `main`. Tab already changed the type that leads, but it could hardly be seen.
- **Unconfirmed:** what clicks on the icons do: the first makes a type lead, the next selects only that one, and Shift takes it out. That there is room for 18 icons, and beyond that every type is one icon with a number. That a single unit or building looks as before.

### Towers are only alike with the same upgrades
- **Decided by Evan:** that towers count as alike only if they are on the same upgrade level. It adds to "Several things can be selected at once", where the level already had to match for buildings.
- **Result:** in `main`, for a double click, Tab and the upgrade buttons.
- **Unconfirmed:** that all of damage, speed, range and fire have to be at the same level, because towers have no level of their own, rather than their sum. That an upgrade still being worked on doesn't count yet. That choosing a target still goes to all selected towers of that kind.

### The Juggernaut can be selected and ordered together with units
- **Decided by Evan:** that the Juggernaut can be part of a selection of units. It replaces that buildings and units never mix, under "Several things can be selected at once".
- **Result:** in `main`, for every building that can walk, at every level. Such a group can be boxed, added to with Shift and kept under a number, and Move, Attack, Stop and Hold go to all of it.
- **Unconfirmed:** that a box takes a Juggernaut with the units, and leaves towers and walls out as soon as one is in it. That the units lead the selection, and Tab goes to the Juggernaut and its upgrades. That it stands behind the others. That with Attack it stops on the way while something is in reach, and doesn't chase a native that moves away. That it takes no part in Patrol and Dig in, and stays where it is.

### Groups stop on the side of the walls they were sent to
- **Decided by Evan:** that units sent somewhere lean towards staying in the same protected area when they stop.
- **Result:** in `main`, for Move, Attack and Patrol, for units gathering at a flag, and for walking buildings.
- **Unconfirmed:** that what counts is how far it is to walk, and that an opening of up to three cells counts as a gap, which costs as much as 12 more cells. That units move closer together, to about half the usual distance, before anybody goes to the other side. That a click on a wall means the side that is closer to the cursor.

### A moved flag only counts for units trained after it
- **Decided by Evan:** that setting a rally point doesn't move units that are out already. It replaces that moving the flag calls all units of the building.
- **Decided by Evan:** that this also goes for a Forestry Station whose flag is on a dense forest: only newly trained woodcutters clear the forest there. It replaces that all woodcutters of the station do, under "Forestry stations train woodcutters, who clear dense forest".
- **Result:** in `main`, for all units.
- **Unconfirmed:** that a woodcutter keeps clearing the forest it was trained for when the flag moves on, and gathers once that is done.

### Groups stay together on the way
- **Decided by Evan:** that units given an order together stay together and keep their places by role, even if that means going as slow as the slowest. It adds to "Groups arrange themselves", where only those in the back waited for those in front.
- **Result:** in `main`, also when a group is sent after a single native, and with a Juggernaut in it, which now takes the same way as the units.
- **Unconfirmed:** that those who are ahead slow down to a quarter of their speed at most, while those behind hurry. That nobody waits for units that are more than 16 cells behind the rest. That a unit stops waiting within 6 cells of its enemy.

### Right-drag always moves the camera
- **Decided by Evan:** that a right drag pans while a right click still gives orders, also with units selected. It replaces the rule about right-drag under the controls of Warcraft 3.
- **Result:** in `main`.
- **Unconfirmed:** that an order is given when the button is let go, for where it went down. That it is a drag after 6 pixels, or 24 within the first 0.18 seconds, so that a slip of the mouse doesn't swallow an order.

### The game got ten speed-ups, and its busiest code is in C++
Finding the ways of natives and moving them is a GDExtension in `native/`. Natives off screen aren't drawn, level ground has fewer points, and the interface refreshes ten times a second.
- **Decided by Evan:** to build all ten opportunities of [issue #45](https://github.com/ergooding/quadrillions/issues/45), C++ included, even though the game isn't slow yet.
- **Why:** so that there is room for larger fights and, later, a bigger map.
- **Result:** in `main`. Natives go exactly the same ways as before. The numbers are under "Telemetry" in [TECH.md](TECH.md).
- **Unconfirmed:** that the built libraries for Windows and Linux are in the repository, so that nobody needs a compiler to play, and that there is no GDScript version to fall back on. That shadows change their detail in two steps instead of four. That the interface, the minimap and the goals of a mission are looked at every 0.1 seconds, and a building that is being placed every 0.2 seconds while the mouse is still.

### A run can be saved and gone on with
F6 and F7 save and load quickly, a window on F5 has all saved games, and a run also saves itself.
- **Decided by Evan:** that a game can be saved, before the work on performance begins.
- **Result:** in `main`, for both modes, the campaign and debug mode. It replaces that an expedition which was left always starts over.
- **Unconfirmed:** the keys. That a run saves itself every five minutes of play and when it is left, and that the last three of each stay. That a loaded game starts paused. That a saved game can bring a campaign back to an earlier moment, so that a lost expedition can be tried again. The other choice was that a lost expedition stays lost, as in most roguelikes. That shots in the air, bodies and what could be undone aren't saved.

### The world selection screen can be read at a glance
Its text is grouped into labelled facts instead of sentences below each other.
- **Decided by Evan:** that the text needed to be reorganized to be more readable at a glance. Evan likes the screen otherwise.
- **Result:** in `main`. Only how it shows; the rules of the campaign are the same.
- **Unconfirmed:** the layout. What a world brings in and pays shows as icons, the strength of its natives as a bar, and its mission and natives each have a heading. Cargo and warnings always show right above the button to launch. The top bar shows what comes in every cycle. Worlds in reach show the strength of their natives on the map, green up to 120%, yellow up to 160% and red above. Doctrines and infrastructure only show their names, and what they do when pointed at.

### Everything has textures made for it
Steel has plates, vents and rust, chrome has circuits, flesh has strands and veins, and the ground has tufts, cracks and layered cliffs.
- **Why:** Evan thinks that the visuals would be much nicer with textures made for a purpose.
- **Decided by Evan:** the strong version. A fainter one and the look without textures were the other choices.
- **Result:** in `main`, for all models, plants and the ground. This replaces the mottling in squares and the blades of grass in "The game looks cel shaded, like a comic". The hard light, outlines and strong colors stay.
- **Unconfirmed:** what each surface looks like. That what natives make is clean, with brick, cut stone, shingles and riveted iron, and that their faces stay plain. That the pixels on models are 64 per cell, and on the ground 32.

### The game measures its own performance
F4 shows how long each system takes per frame, and every run writes it to a file.
- **Decided by Evan:** telemetry comes before a bigger map, because a bigger map has enough implications that the current state should be known first.
- **Result:** in `main`, with a benchmark that plays the same scenes every time. The first findings are in "Telemetry" in [TECH.md](TECH.md).
- **Unconfirmed:** that it records every run unless it is turned off in the settings, only on the player's computer. That the last 20 runs are kept. The key F4.

### New worlds are explored, and held worlds can rise up and be lost
The campaign uses both modes and all civilizations. A new world is always Exploration, The Cradle included, with different goals: drive the natives out, finish a project, or ship resources home. After an expedition the natives of a held world sometimes rise up. The next expedition can defend it, which is played as Waves and pays a reward. If it is ignored or not held, the world and its infrastructure are lost, but no charter.
- **Why:** Evan wants the campaign to have the potential for exploration and for defense, and the different factions. A defense must never come first, unless a world is already captured.
- **Decided by Evan:** the plan above. It replaces "Not picked: held worlds that get attacked" under "A campaign is a run of its own", and that the campaign's missions stay Waves.
- **Result:** in `main`. Campaigns that were saved before go on. Their unplayed worlds may get another mission and other natives.
- **Unconfirmed:** a chance of 15% for each held world after each expedition, never where that expedition was, and one uprising at a time. That comes to one or two in a campaign. That holding out takes 7 or 10 waves. That a lost world can be captured again, but gives a doctrine only the first time. That city-states hold the outer ring, industrial nations The Cradle, and each ring between has all three. That Harvest and the new Quarry also ask for one destroyed settlement, so that nobody can win without meeting the natives. That the assault a project calls is at least as strong as a seventh wave, and a ninth on The Cradle, because the player can prepare in peace now.

### The player's society is the cult of a monster god
The player's people are not human, and not even one species. They are adherents of a religion that worships a monster god. "Our only desire is to consume."
- **Why:** Evan likes that they are not a broadly defined single species.
- **Decided by Evan:** their technology is gross, sloppy fluid pneumatics that power angular chromed circuitry, like the greebles on the space models of 70's and 80's science fiction. Units have an augmented human shape, close to the first samples, and move with more articulation, above all in the arms. Evan named the balance that Doom finds for its monsters as a reference for that. Designs stay original.
- **Decided by Evan:** all units are rebuilt this way, after samples of five, and the workers with them.
- **Result:** in `main`. All fourteen fighting units with what their upgrades add, the worker, the woodcutter and the quarrier. This replaces the looks in "Enemies and all units are modeled" and the worker as a small walker. Buildings and the Juggernaut still have their look from before.
- **Unconfirmed:** each design. That the round, toothed mouth is the sign of the cult and is on everybody and everything. That members of a unit all look the same, while each kind is another species. That those on wheels are people bolted to their wagons, and that a Martyr is somebody tied around the bomb. That workers wear a helmet and an apron in the color of their trade, and that Maulers are smaller so that eight fit in their line.

### The player's units die dramatically
Units no longer just disappear. How one dies depends on what killed it: it falls over, swells up and bursts, is torn into pieces of its own model, or flails about in flames. Vehicles and giants stagger while parts fly off, and crash down so that the ground shakes.
- **Decided by Evan:** a more dynamic and dramatic death system for units. No reason recorded.
- **Result:** in `main`, for every unit, with whatever model and grafts it has. It is only a look: a unit is gone from the game as soon as it has no health, as before.
- **Status:** locals die like this too since 2026-12-30, see "Locals die dramatically, and giants fall apart as they get hurt". At most 240 pieces are there at once since then.
- **Unconfirmed:** that "units" means the player's, so that natives still fall or splat as before. All kinds of deaths and their settings: that 45% of those killed by an ordinary hit burst, that a blow of half the health tears one apart, and that explosions tear most apart. The magenta fluid. That bodies lie for 5 seconds, giants for 9, and pieces for up to 6, with at most 120 bodies and 220 pieces at once. That doubles still just disappear.

### What is gained adds up in faint counters
Kills no longer show an icon each. A see-through counter such as "+240" with the icon of the resource adds up what is gained.
- **Decided by Evan:** the icons distracted without telling much. Something should still come up, but less opaque and added up into one counter per resource.
- **Result:** in `main`, for kills, finds and felled trees.
- **Unconfirmed:** that there is a counter for each fight, over the place where it began, rather than one for the whole map. That gains within 10 cells or close by on screen share one. That it stays until 1.6 seconds after the last gain and then fades, at 60% opacity.

### The drone feed starts out fainter
- **Status:** the other parts got new defaults on 2026-12-29, and all were replaced on 2026-12-30.

At 60% strength and 40% interference it was too strong.
- **Decided by Evan:** about 20% strength and 15% interference, where it starts to feel good. Something still felt missing.
- **Result:** in `main`, with those defaults.
- **Unconfirmed:** what was missing. Four parts of a tube television were added, each with a slider: glow, afterimage, softness and glass (a bowed rim and a reflection). They start at 50%, 40%, 20% and 50%, and are there in full at a low strength, like the readout now.

### The screen can look like an 80s drone feed, and there are settings
- **Status:** since 2026-12-29 the readout is off at first, and the effect lies only over the world.

An effect of video tape, antenna and tube television lies over the screen, as if the player watched through a drone with the technology of the 1980s. It can be faded and turned off.
- **Decided by Evan:** the effect, that it can be faded and toggled, and that the game gets some settings.
- **Result:** in `main`. See "The drone feed" and "Settings" in `DESIGN.md`.
- **Unconfirmed:** that it is on at first (its strength was changed later the same day, see above), and also lies over the interface. The readout with the clock, heading and height. That the picture isn't bent like a real tube, because clicks would miss. (Replaced on 2026-12-30 by "The glass of the drone feed warps the picture near the edges".) F3 for the effect, and F10 for the settings, which only paused before. Which other settings there are: full screen, moving at the edges, and camera speed.

### Each civilization fights its own way
City-states hold together, kingdoms charge and industrial nations shoot, so each asks for another defense. This replaces that all three have the same roles with the same numbers.
- **Decided by Evan:** the proposal, which has:
  - City-states: Spear Guards cover those close to them against direct shots. The Sun Mirror burns one building from afar, more and more.
  - Kingdoms: Knights get up to speed on straight ways, and their first blow hits hard and throws units. The Covered Ram shields whoever walks behind it.
  - Industrial nations: Fusiliers shoot too, the Steam Tank shells groups of buildings, and Gas Carriers leave burning ground. Their waves are smaller.
  - Light troops stay the bulk of every wave, nobody breaks through walls that they would walk around, and the route preview stays exact. All three are about equally strong. How a civilization fights shows before the player lands.
- **Result:** in `main`. In scripted battles against the same defenses, sixth and tenth waves on two maps did about as much harm for city-states and kingdoms, and roughly a fifth less for industrial nations.
- **Unconfirmed:** all numbers. That shells, explosions and blows by hand get through shields, and that shields never stop more than 60%. That a Knight keeps its speed in a gentle bend, and that those who guard a post don't charge. That the Sun Mirror and the Steam Tank shoot at buildings before units and at walls last. That a mirror starts over when it has to fight somebody. That a tank's shell lands where it was aimed at, so whoever walks on gets away. That burning ground hurts natives too, for eight seconds, and doesn't spread.

### Groups arrange themselves
Units that are sent somewhere together line up by what they do: those who fight hand to hand in front, those who shoot behind them.
- **Decided by Evan:** that units organize themselves in sensible ways, such as melee first and ranged at the back. Wardens have shields and go first, and Grinders count as ranged and go behind them.
- **Result:** in `main`, for Move, Attack and Patrol. See "Armies" in `DESIGN.md`.
- **Unconfirmed:** the eight rows, with those that close the way before the others of their kind, except that Wardens stand before everybody, also when their shields are down, and those that can't fight last. That Grinders stand behind whoever fights hand to hand but ahead of those who shoot far, because their blast reaches 3.2 cells. That the front faces the natives' route after a Move, and ahead after an Attack or a Patrol. That units further back slow down, to a quarter of their speed at most, until those in front are ahead of them. That Menders and Lures now come along when the others are sent to attack a spot. Units that gather at a rally point don't arrange themselves yet.

### Scatter Towers are taller than walls
Their barrels are above the top of a wall, and the whole tower is about as tall as a Gun Tower.
- **Decided by Evan:** that they were not tall enough next to walls.
- **Result:** in `main`. Only the looks: what they reach and hit is as before.
- **Unconfirmed:** how much taller. That the Mortar stays low, because it shoots up (**replaced** by "The Mortar stands above a wall").

### Portraits have the comic look too
The turning models beside the description and in the handbook are drawn like the game: the same light, shadows and dark lines.
- **Unconfirmed:** a grey-blue background, because dark lines don't show on black. They are as sharp as the window, not as coarse as the interface. The icons on the buttons are made the same way.

### Every native can attack every unit and building
All natives can attack all of the player's units and buildings, and look for another target once they can't get to theirs any more.
- **Decided by Evan:** all of that.
- **Result:** in `main`. Natives of a wave now leave their way for any unit near it, not only for those that close it. Natives of a territory try the next nearest unit, and then buildings, if walls or cliffs are between. Thorn Spires hit buildings as well. Bloats reach wide units. This replaces the part of "Natives attack units that close the way before they go around" that left out units that stand alone.
- **Unconfirmed:** that a unit that doesn't close the way draws only two natives of a wave at a time, from up to 16 cells, so that the rest stay on the route that the preview shows. That building sites aren't targets, and nobody is while riding an elevator.

### A warning when the first wave starts
The words were replaced on 2027-01-01, see the entry about "HOSTILES INCOMING".

"The locals have been alerted to your presence" flashes across the view when the first wave sets out, and never again in that run.
- **Decided by Evan:** the words, roughly, and that it comes only once (**replaced** by "Every wave comes with "HOSTILES INCOMING"").
- **Result:** in `main`.
- **Unconfirmed:** how it looks. That in Exploration it comes with the first wave too, and not at first contact, which has a message of its own.

### The natives are civilizations, and the player is the monster
The player is the sci-fi monster species that consumes the universe. The natives are civilizations that don't travel through space, with varying degrees of technology, and they look civilized. This replaces the flesh, hide and bone they had, and that natives never wear metal.
- **Why:** Evan wants to avoid anything that equates "natives" with "savages". They are called locals since 2026-12-29.
- **Applies to** looks, names and text. Nothing about natives may show them as tribal, animal or lesser, at any level of technology.
- **Decided by Evan:** to keep all three civilizations from the samples, as different enemies: city-states, kingdoms and industrial nations.
- **Result:** in `main`. Each has seven kinds of soldiers and machines, five kinds of buildings, and names of its own.
- **Unconfirmed:** the names and texts. That a world has one civilization: city-states in the outer ring of the campaign, then two rings of kingdoms, then industrial nations up to The Cradle, and elsewhere by the number of the map. That the player's species is not called settlers any more. That large natives out in the world became posts that somebody holds.

### Units get upgrade paths, and more kinds
Fourteen kinds of units in three power steps, each with a path of three upgrades. They are built in this order: first the Marksman, Bulwark and Breaker with upgrades 1 and 2 for everybody, then the Lure and the Impaler, then the Revenant and upgrade 3.
- **Why:** Evan wants a more robust set with a clear progression of power and roles.
- **Decided by Evan:** the proposal ([Unit lineup](https://claude.ai/artifact/M7zmZbe6TtUiDXFamJTsCk)) and its order. That units have upgrade paths of their own, which are made at a building and not on the unit.
- **Result:** all of it is in `main`. An upgrade counts for all units of its type, also for those in the field, for the rest of the run. Behemoths now need Musculature, not Grafting.
- **Unconfirmed:** all numbers, prices and times. That each building works on one upgrade at a time while it goes on training. That a Bulwark is a squad of four shields of one cell each. That a Breaker does twice the damage to native buildings. That health bonuses can't bring a unit above 95% of a wall, which the game now enforces; before, a Behemoth with every bonus was stronger than a wall. That the Strider and the Behemoth moved to a page of the Factory (G), to make room for upgrades (U). How the third upgrades work in detail, such as that a Decoy lasts 8 seconds, that natives can be stunned or frightened again only after 6 seconds, that Terror is the one other thing besides `Holding` that takes natives of a wave off their way, and that a Mender with Growth heals walls without a worker, although repairs take one.

### The game looks cel shaded, like a comic
Light falls in hard steps, models have dark outlines, and colors are strong. The ground keeps its pixels, and surfaces a little texture. This goes on from "Nothing in the pixelated look is smoothed".
- **Why:** Evan asked for a more cel-shaded approach. Of two trial versions, a restrained one and a full comic look, Evan preferred the full one with some of the texture of the other.
- **Result:** in `main`, for everything with a model, plants and the ground.
- **Unconfirmed:** which texture that means: the pixelated ground with its blades of grass as in the restrained version, and faint mottling in squares on buildings and units. That smoke, explosions, flames, flashes, clouds and the shade of clouds have hard edges and flat tones too; until now they stayed soft on purpose. That lines get fainter far away, so a swarm doesn't turn black, and that grass and the edges of the ground have none.

### Units can find resources on the map
Things lie around on the map that units can find and take. Each gives resources once.
- **Decided by Evan:** all of that, and to start with one-time amounts.
- **Result:** in `main`, in both modes.
- **Unconfirmed:** the three kinds and what they hold: Supply Pods (60 money, 30 stone, 30 timber) and Fresh Carcasses (60 organic material) lie free, about nine on a map, and every territory of natives has a Wrecked Hauler (200 money, 80 stone, 80 timber, 60 organic material). That any unit can take one, workers too, by staying beside it for 4 or 6 seconds. That none lies where the Town Hall can land, and that nothing can be built on one before it is taken.

### Natives attack units that close the way before they go around
Each unit that closes the way holds a small number of natives of a wave. Once it does, the others follow their path around it as before. This changes "Natives don't leave their route for units".
- **Decided by Evan:** all of that. Evan calls them "wall units".
- **Result:** in `main`. The route preview still shows the way of everybody who goes around.
- **Unconfirmed:** that this means the Factory's units while they stand, and not stone walls. How many each holds: Mauler 8, Spitter 4, Strider 5, Behemoth 10, and 3 for the Lobber, Mender and Martyr. That natives come from up to 16 cells away. That a dug-in army holds any number as before, and so does a unit in the only way in.

### Fog has two levels
Land that was never explored is fully hidden. Explored land that is out of sight looks as unexplored land did before. This replaces "Unexplored land shows its shape under dark fog" in the entry about fog and first contact below.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`, on the map and the minimap.
- **Status:** since 2026-12-29 unexplored land is covered by mist instead of black. Explored land is lighter since "The land beyond the map is slightly darker fog".
- **Unconfirmed:** that the landing screen shows the land around the landing zone, as far as a building area could reach (58 cells from the middle), and hides the rest; and that this land counts as explored after the landing. That amounts of deposits only show for explored land. That the mark of an order shows over the fog.

### Natives chase the player's units
Natives that hold a territory or guard a settlement go after units beyond their territory, so that the player can pull them towards defenses. This changes "Large natives hold territories", where they never left it. Natives of a wave still don't leave their way for units, because the route preview has to stay true.
- **Why:** Evan wants to pull enemies towards defenses, and they went back to their place too soon.
- **Result:** in `main`.
- **Unconfirmed:** that a chase starts when something of the player's is in the territory or hurts one of them, and that the whole group joins. That they follow whoever is within 16 cells, however far that leads, and turn back 12 seconds after they lost sight of everybody. That they attack buildings they come across on a chase.

### Hulks don't live near the start
Hulks are too strong for the land around the first base.
- **Decided by Evan:** that they shouldn't be around the initial base areas.
- **Unconfirmed:** at least 45 cells from the Town Hall to the edge of the territory of any group with a Hulk; others keep 20. That nests of 14 Skitters take the Lone Hulk's place nearby. That Hulks still come with waves from the fifth on, as before.

### Buildings on a cliff leave the ground below alone
A building only shapes ground that one can get to from it without crossing a cliff or a lake. This changes "Buildings flatten the ground at its median height".
- **Why:** Evan found that towers along a cliff's edge deformed the ground below for no reason.
- **Result:** in `main`.

### The base unit needs no organic material
- **Why:** Evan calls it a critical problem that every unit needed some. A run starts without any, and it only comes from killed natives.
- **Result:** in `main`, for the Stalker.
- **Unconfirmed:** that the base unit is the Stalker, which now costs 15 money instead of 10 money and 5 organic material. A proposal for more units will look at this again.

### The Factory builds obstacles, and the Barracks trains individual units
Units that close the way are built at a Factory, and individual units stay at the Barracks. Changed by "Each size of unit needs a new step, and unused units are set aside".
- **Why:** Evan: part of the balance is that the game needs a more robust unit set.
- **Result:** in `main`. The Factory replaces the Flesh Vat and the Grafting Hall, whose units all close the way by now. The Barracks has only the Stalker so far; more units are an open issue.
- **Unconfirmed:** that there is one Factory for all of them, and that squads, the Strider and the Behemoth count as obstacles, because all of them close the way. That it needs no research, so that squads are there from the start, and that Grafting now unlocks the Lobber, Strider and Behemoth, and Symbiosis the Mender and Martyr. The prices: 100 money, 30 stone and 30 timber for the Factory, and 50, 10 and 20 for the Barracks instead of 80, 20 and 30. The vehicles on a page of their own (V). The letters R for the Factory and H for the Elevator, whose E was also that of circles of walls.

### Waves and Exploration are two modes
**Waves** is the game as it was: waves come on a timer and the last one has to be beaten. **Exploration** starts in fog, and is won by destroying all enemy structures.
- **Why:** Evan's request. No reason recorded.
- **Decided by Evan:** the two modes, and that Exploration is won by eliminating all enemy structures. Evan also asked for all the other open issues to be built in the same go, so the steps that were to be played one at a time (#29, #30, #31) are built without that.
- **Result:** in `main`. The main menu has a button for each.
- **Unconfirmed:** that the mode belongs to a mission. That the campaign's missions so far stay Waves, and four kinds of world also offer a new Exploration mission, Purge (250 money and 150 organic material as a reward); the Cradle keeps its last stand. An unplayed world in a saved campaign may get another mission by that. That the tracker shows how many settlements are left, but not where. That native buildings can be destroyed in Waves too, which weakens the waves in proportion, and ends them once no building is left to send any.

### Native buildings send the waves, and can be destroyed
Natives set out from specific buildings, which stand in bases out in the wild. This replaces "Waves come from native settlements" and its huts, and builds "Native villages will become single buildings that do something".
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`, with a model for each.
- **Unconfirmed:** the five kinds and their numbers: the Brood Pit sends the waves, the Warren lets out Foragers when its base is attacked, the Thorn Spire shoots, the Blood Well heals natives and buildings around it, and the Hide Hut only holds loot. Bases of 5 to 13 buildings, by how good their spot is, at least 75 cells from the middle of the map. That towers and units shoot at native buildings only when no native is in reach. That the limit on landing near natives is gone, because the bases are far out now.

### Large natives hold territories
Between the waves, large natives stand alone or in small groups in the wild, each with a territory.
- **Why:** Evan's vision under "The game combines mazed tower defense with commanding armies", as a step of the design Evan agreed to (#31).
- **Result:** in `main`, in both modes.
- **Unconfirmed:** five kinds of groups. Eight per map, and one beside about half of the bases. That they attack whoever enters, go back when left alone (since then they chase, see "Natives chase the player's units"), never come back once killed, and don't count as part of a wave. The orange outline while planning, once they were seen.

### Units have four ways to move
On foot, on wheels, on legs, and as a giant. This changes "Resources are denser and stand in the way of the swarms" and "Maps have distinct levels", where cliffs and dense forests are closed to all units.
- **Why:** Evan wants units that handle a variety of terrain believably. The four ways are in the design Evan agreed to (#31).
- **Result:** in `main`.
- **Unconfirmed:** all numbers. On foot, mire halves the speed. Wheels can't cross mire and are slow on ramps. Legs wade through mire and climb cliffs one level high, slowly and without fighting. The giant tramples dense forest, which stays open for everybody. Wheels and legs need gaps of two cells and the giant of three. A group that is sent together takes a way that all of it can take. The natives feel terrain as before.

### Vehicles close the way
The Lobber, the Mender and the Martyr are vehicles of two by two cells that close the way while they stand (#29). They were single creatures that stood alone.
- **Why:** the second step of "The player's units are mobile obstacles".
- **Result:** in `main`, with new models.
- **Unconfirmed:** all numbers, including their upkeep of 16, 12 and 8 money a minute and higher prices. That only the Stalker is left of the cheap units that stand alone.

### The Behemoth sweeps, and the Strider walks over cliffs
The Behemoth is a creature of three by three cells that closes the way (#30). It attacks in sweeps with a wind-up of a second, which hit and throw everything in front of it. The Strider is the walker of the design (#31), a pneumatic frame with grafted muscle.
- **Decided by Evan, earlier:** giants attack in large sweeps, and the sweep must physically move the enemies it hits. Evan's example for a unit was tanks or mechs that use pneumatics and grafted material to move, attack and defend.
- **Result:** in `main`. The arc of a sweep shows on the ground while the unit winds up.
- **Unconfirmed:** all numbers and looks. That the Strider comes from the Flesh Vat, has a gun, and sweeps with an arm up close.

### Elevators carry units between levels
The player can build elevators that take units from one elevation to another.
- **Why:** Evan: "then the player can leverage different positions to amass resources".
- **Result:** in `main`.
- **Unconfirmed:** that an elevator stands at the foot of a cliff and reaches up to two levels (replaced since: see "Elevators have no greatest height"). Its price, health and speed. That units, gatherers included, take it by themselves whenever it is the shorter way, 12 people or one wide unit per ride. That natives can't use it. That whoever is riding when it is destroyed ends up unhurt at the nearer end.

### Repairing takes a worker
Repairing something needs at least one worker beside it. This changes "A building's actions follow from its parts, plus repair and targeting", where a building repaired itself.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`.
- **Unconfirmed:** that more workers are faster. That the player still orders each repair, after which free workers come by themselves, or sends workers with a right click on the building. That this puts out a fire sooner only while somebody works on it.

### What is left in a deposit shows
The player can tell how many resources are still available at every resource node.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. Pointing at a deposit shows what is left in that cell and in all of it. Holding Alt shows it for every deposit in view, as does placing or selecting something that gathers it. A selected Stone Cutter or Forestry Station says how much is left nearby.
- **Unconfirmed:** those ways to show it, and that nearby means within 18 cells of the building.

### What is removed leaves traces
Resources that are gone leave evidence of it, such as a tree stump or tiny rocks.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`.
- **Unconfirmed:** that it is the same whether something was used up, cleared, burnt or trampled. That the traces stay for the rest of the run, unless something is built on them, and have no effect.

### Gatherers use up the deposits
Every deposit holds an amount of its resource. Gatherers take from it, and once it is empty, it is gone from the map.
- **Why:** Evan's request. No reason recorded.
- **Decided by Evan:** dense forest and rock that are used up just open the way, for natives too, so that the player has to stay aware.
- **Result:** in `main` (#39). It replaces that deposits never run out.
- **Unconfirmed:** 40 stone in a cell of rocks and 160 in solid rock, 36 timber in loose trees and 120 in dense forest. That they shrink as they empty, and nothing grows back. That clearing dense forest still gives only 2 timber.

### Waves start when the player finds the first enemy base
In Exploration, natives come from specific buildings in bases out in the wild. A fog of war hides the bases, so the player has to explore. No wave sets out before the first base is contacted, and where a base's swarm comes from and goes doesn't show until that base is revealed.
- **Why:** Evan wants the player to have to explore, with time to build up the base meanwhile.
- **Decided by Evan:** a base is contacted as soon as the player sees it. The player may wait forever before that, and playing will show whether it is too safe. Unexplored land shows its shape under dark fog, and only the natives are hidden. (Changed since: see "Fog has two levels".)
- **Result:** in `main` (#32 to #38), for the Exploration mode only.
- **Unconfirmed:** how far everything sees. That what was explored but isn't in sight now is half dark and hides natives, but not buildings that were found. 60 seconds from the contact to the first wave, which comes from the base that was found. That later waves add the nearest bases, also unknown ones (changed since: see "A settlement that is found warns the others"); the preview then says that some come from a settlement that wasn't found. That starting a project counts as contact with all bases.

## 2026-12-27

Evan asked for all open issues to be worked out and built on one branch, `issues-autonomy`, without anybody to ask, and to review the result afterwards. Evan's direction for it: a hybrid of 4X and roguelike, whose levels combine unit-based RTS and tower defense in the way of They Are Billions. Unless an entry says that Evan decided it, **everything in this section is Claude's pick and Unconfirmed**, the numbers included. [docs/ISSUE_REVIEW.md](docs/ISSUE_REVIEW.md) goes through it issue by issue. Evan had the branch merged into `main` later that day. The merge confirms none of the picks.

### The heavy hordes come early
**Changed on 2026-12-30** for Waves runs and uprisings, by "Waves runs and uprisings start with a horde, and waves can be called early".

The size, length and density that the seventh wave had are there from about the fourth, and the waves before it are as dense for their number of settlements.
- **Why:** Evan found that wave the first one heavy and long enough for the towers to really shoot, and seeing towers churn through hordes is part of the fun. The mix of weaker natives and how densely they come were what worked.
- **Result:** in `main`, on every kind of world.
- **Unconfirmed:** the first wave stays small (about 24), because a slow player with two or three towers lost to a first wave of 80. Then about 200, 350 and 530, where it was 56, 113 and 210. The seventh has about 1,000 instead of 650, and the final assault about 1,800, as before. That Hulks come from the fifth wave instead of the third, so that early hordes are weak natives. That a stream has at least 4 natives a second. The times between waves stay.

### Nothing in the pixelated look is smoothed
Pixels stay hard, on the ground and in the interface. Evan compared the soft look to an SNES game that is antialiased.
- **Why:** Evan doesn't like the smoothing.
- **Result:** in `main`. It was no post-processing: the ground was colored in pixels, but its kinds, shores, puddles and stones blended softly into each other. They now change in hard steps with ragged edges, and the edges of splats and of the sun's shadows are hard too.
- **Unconfirmed:** that this was what Evan saw. That shade from clouds and crowds still gets darker gradually, though in the ground's pixels, and that smoke, fire and the clouds themselves stay soft (both replaced by "The game looks cel shaded, like a comic").

### Prices are easy to see, and the interface is finer, like Diablo 2
The look was replaced on 2026-12-31, see "The interface is an 80s computer".

Costs must be easy to read. The interface moves up slightly in resolution, towards the time of Diablo 2. This builds on "The interface follows Warcraft 2 and StarCraft 1, with original art".
- **Why:** it was hard to see how much things cost.
- **Result:** in `main`. Prices are icons with numbers, on the button itself and large in its tooltip, and red where the player is short. The top bar shows what the thing pointed at or placed would take, for a wall the whole line, and otherwise the upkeep per minute.
- **Unconfirmed:** the look: dark stone, bronze rods and studs, letters with small feet, and icons that are pictures of the actual models. That tooltips show upkeep and training time next to the price. Larger buttons, and a slightly taller top bar and middle panel.

### Natives fall the way they were shot, and the smallest splat
The splats were replaced on 2026-12-31, see "Big fights are wet, with a fluid engine".

A native that is killed falls over in the direction of the shot. The smallest ones burst into a splat instead.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. It is only a look.
- **Unconfirmed:** that they fall away from whoever hit them, not towards them. That of all types only the Skitter splats. That tall ones fall slower, bodies lie for 1.6 seconds and then sink, with at most 250 at once, and splats dry up within 9 seconds. That one killed by fire falls forwards. That a Skitter thrown by an explosion splats where it lands.

### Weapons have visible punch, above all towers
Every weapon has its own kind of shot instead of a thin line: a flash that lights up the ground, smoke, tracers or a shell, recoil, and a hit that throws up sparks and dirt.
- **Why:** Evan found that firing felt like Asteroids, and wants more visual punch from the towers.
- **Result:** in `main`, for every building, unit and native that shoots.
- **Unconfirmed:** all looks. That a shell from a Mortar (0.75 seconds) or a Lobber (0.6 seconds) now takes time to land, follows its target, and hurts only then; if the target dies first, it lands where that was. All other shots still hit at once, and only look as if they fly. That turrets snap to their target when they shoot. That splash damage no longer draws a ring.

### Specialized workers gather the resources
Every resource node (Stone Cutter, Forestry Station) comes with a specialized worker once it is built, and more can be built there. They are how resources are gathered. They bring them back to the node in batches, and can roam to any deposit around, but the nearest to their node comes first. This replaces extraction buildings that collect from the cells in reach by themselves.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. "Gathering" in [DESIGN.md](DESIGN.md) says how it works.
- **Unconfirmed:** 6 stone or timber per batch and 8 seconds to gather it (now only at level 3, see "Gathering starts slower and has three levels"), so one worker beside its deposit brings in about 42 a minute, two about 84 and three about 126. A node used to bring in 60 to 90 a minute at a good spot and up to 150 at the best one. That another worker costs 30 money and 8 seconds, and that each takes up 1 of the supplies, the free one too. That nearest means the shortest walk from the node, around walls and cliffs. That a cell has room for one worker, so more of them go farther. That deposits still never run out (replaced by "Gatherers use up the deposits"). That the worker of the Forestry Station is the Woodcutter, who still clears dense forest where told to, and that the one of the Stone Cutter is a new Quarrier, a blue version of the Woodcutter's walker. That a right click sends selected ones to another deposit, until their next order. That workers whose node is gone help the nearest other one, and that a new node takes one of those in instead of bringing another, so that demolishing and rebuilding doesn't make free workers.

### Units are mobile obstacles, or stand alone and are cheap
The player's units are split into two groups: those that serve as mobile obstacles, and those that stand alone. Mobile obstacles take upkeep while they live: some money every minute. Who can't pay has them fight worse, but never die. Cheap units have no upkeep.
- **Why:** the ones that stand alone should be cannon fodder for exploring through the territories, so they must be significantly cheaper. Evan also wants more cost to manage.
- **Result:** in `main`, for the split, the prices and the upkeep.
- **Unconfirmed:** who is in which group. Maulers, Spitters and the Juggernaut are mobile obstacles. Stalkers, Martyrs, Menders and Lobbers stand alone. The Behemoth belongs to the obstacles, but only closes the way once #30 is built. (Since 2026-12-28 it does, and Martyrs, Menders and Lobbers are obstacles too: see "Vehicles close the way".) That the Stalker is one creature instead of a squad of four, comes from the Barracks without research, and has the key T there. All prices, training times and the health and damage of the Stalker and the Lobber, which are lower than before so that cheap units don't replace squads. The prices of the mobile obstacles stay as they were. An upkeep of 20 money a minute for Maulers and 15 for Spitters and the Juggernaut, where a new Town Hall brings in 180. Half of the damage while it isn't paid. No upkeep for the Behemoth until it closes the way.

### The player chooses where the Town Hall lands
A run starts with a look over the whole map. The player picks a spot within a certain radius, and the Town Hall comes down there from orbit.
- **Why:** Evan wants the player to make a choice about which resources to prioritize.
- **Result:** in `main`, for skirmishes, debug mode and expeditions.
- **Unconfirmed:** that "command center" means the Town Hall. That the radius is 30 cells around the middle of the map, never closer than 45 cells to a native settlement, with one open cell on every side. That the screen counts the stone, timber and room in the building area and the way to the nearest natives. That the middle keeps its deposits, so it is always a safe choice, and other spots can have more of one and less of the other. That time only starts after the landing, and that a landing can't be taken back. That the same number still gives the same map, but how the natives walk also depends on the landing. How the descent looks.
- **Status:** since 2026-12-29 a circle goes down first, on a fogged map. See "A circle goes down on the fogged map first, and then the Town Hall lands in it".

### Armies march together and can dig in
An army is what the player selects or keeps under a number. Dig in turns it into a closed ring that the swarm goes for like for a building.
- **Why:** Evan wants armies to be able to become their own defensive position when a swarm comes, and chose this as the first step of [Armies in the world](https://claude.ai/artifact/XwVa6pQQWZ1KV23wp9amZj).
- **Result:** in `main`. Large natives with territories, the walker and terrain for units aren't built yet (#31).
- **Unconfirmed:** 10 seconds to dig in and 5 to pack up. That a unit that is dug in takes 60% of the damage, but never lasts longer than 95% of a wall, so stronger walls also help armies. That shots reach 20% further. That natives go for the ring from as far as for a building (30 cells). That squads who fight hand to hand form the ring and the others stand inside, and that cliffs, rocks and buildings are part of the ring. That nobody moves up when a squad in the ring falls. That units ordered together walk at the pace of the slowest, also without digging in, except when they go after one native. The key D.

### Towers shoot over and through buildings
A building between a tower and its target never stops the shot. The rest of the model for shots stays as it is.
- **Why:** Evan requires it. No reason recorded.
- **Result:** in `main`. It already worked like this, so only the rule was written down.
- **Status:** cliffs still stop direct shots, see "Cliffs stop direct shots, and climbing weakens hand-to-hand attacks".

### Large explosions throw everybody around them
Explosions push everything away in a physical simulation, and look much more prominent.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`, for Mortars, Martyrs and Bloats. The push is a setting that any attack can have, also as a sweep to the front, for the Behemoth (#30).
- **Unconfirmed:** that both sides are thrown, but damage and whom it hurts stay the same. That nobody is thrown past a wall, a standing squad or a cliff, because of the mazing below. That they throw about twice as far as they hurt. All weights, and that Matriarchs and Behemoths don't move. That thrown natives lose about a second and a half, which makes Mortars stronger, and can't be thrown again for two seconds after. That the Lobber and the Scatter Tower don't throw anybody. That the ground stays scorched for 14 seconds, and that the camera shakes a little.

### The style leans into gross body horror
Evan compared the player's side to the monster of an old creature film, and wants more of that: weird, gross body horror in the spirit of David Cronenberg.
- **Why:** Evan loves that kind of thing.
- **Result:** the direction for all art from here on, on top of "colony machines that get grafted with native parts". Designs stay original: no creature or scene of a film is copied. In `main` so far: flesh is wet, veined and ripples, and turrets, Juggernauts and Town Halls from II on have slime, blisters and stretched skin.
- **Unconfirmed:** how all of that looks, and that the first level of everything stays a clean machine.

### Damage shows on whatever gets hit
Everything shows signs of wear as it takes damage. It is not worn from the start.
- **Why:** none recorded.
- **Result:** in `main`, for buildings, walls, towers, units, workers and natives. It goes away when they are repaired or healed.
- **Unconfirmed:** how it looks: soot and scratches first, then holes with glowing edges and lamps that go out, and wounds on what is alive. That buildings, but not walls, smoke from half of their health on. That there are no flames, because fire spreads in this game. That it is drawn in squares.

### The turrets look like the player's species
A second pass on the Gun, Scatter and Mortar turrets, now that the player's species is more explicit.
- **Why:** the species is being established more explicitly.
- **Result:** in `main`. Only looks changed.
- **Unconfirmed:** the design. A turret is a head with one lens on a neck, and holds on to the ground with claws. What its upgrades add was replaced by "Upgrades of towers show what they do".

### The Juggernaut has a mighty upgrade tree
It branches, and every step looks bigger and more monstrous than the one before.
- **Why:** Evan needs it. No reason recorded.
- **Result:** in `main`. "The Juggernaut" in [DESIGN.md](DESIGN.md) lists the levels.
- **Unconfirmed:** the whole tree: that Juggernaut II comes first, that it then becomes a gun, a fortress or a beast, which rules out the others, and that each of those has one more level. All names, numbers, prices, upkeep and needed research. That the first Juggernaut is a clean machine now, and gets its flesh with II. That buildings can have armor, heal those around them and stomp, that a stomp throws only natives, and that it can be upgraded on its way. That the fortress carries a building area along, which counts where it stands. That the last fortress has four times the health of a wall. How all of them look.

### The Juggernaut is a walking piece of Town Hall
- **Why:** Evan wants it more in line with the Town Hall progression and its grotesque nature.
- **Result:** in `main`. Speed, damage, health and cost stay the same. This look is now that of Juggernaut II, see "The Juggernaut has a mighty upgrade tree".
- **Unconfirmed:** the design. It has the hull, ribs, jaw, glowing heart and gun of a Town Hall III or Citadel, on four legs of bone and muscle. It is 2.6 high instead of 1.9, stands up to walk, turns to where it goes, and sits down to close a gap.

### A new campaign can be started at any time
The menu offers it beside continuing the saved one.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`.
- **Unconfirmed:** that there is one campaign at a time, so a new one replaces the saved one for good. That the game asks first only if an expedition was already sent and the campaign isn't over, or if the saved one can't be read.

### Towers go on being placed until the player stops
Placing a tower doesn't end placing. The player can place more until they cancel with a right click or another standard way.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`.
- **Unconfirmed:** that this is only for towers, besides walls. Other buildings still need Shift for more than one.

### Building is only possible within a radius
It starts as a radius around the Town Hall alone. Forward Operating Bases add a radius of their own. (They are called Pilgrim's Waystations since 2026-12-29, and are Civic.)
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. "The building area" in [DESIGN.md](DESIGN.md) says how it works.
- **Unconfirmed:** 28 cells around the Town Hall, at every level of it. That covers its plateau, the ramps that lead off it and the starting deposits, about 2,000 cells to build on. 18 cells around a Forward Operating Base, which costs 120 money, 40 stone and 40 timber, has 150 health, takes 20 seconds of work and needs no research. That a Forward Operating Base must itself be within the area, so they are built outward one after another, about two to reach the nearest natives. That it only counts once it is finished. That walls, towers and extraction buildings follow the same rule. That buildings outside, after their base was lost, stay and keep working, and that undo can put them back. That units and walking buildings go anywhere. The key K, and that it has no model of its own yet.

### The game combines mazed tower defense with commanding armies
Large armies move through the world, and can become their own defensive position when a swarm comes. Between swarms, the world holds larger natives, alone or in small groups. Offensive units handle a variety of terrain in a believable way. An example is a tank or mech that moves, attacks and defends with pneumatics and grafted material.
- **Why:** the player pushes out to colonize the worlds and extract their resources.
- **Status:** Evan agreed to build [Armies in the world](https://claude.ai/artifact/XwVa6pQQWZ1KV23wp9amZj), one step at a time. The first step is in the entry above.

### Skitters are the swarm
They are by far the most numerous natives, much smaller than the others, and a Forager looks big beside them. This replaces Foragers as the common native. Bigger natives belong more to the armies and to exploring, which isn't designed yet.
- **Why:** Evan agreed to the suggestion. No reason recorded.
- **Result:** in `main`, on every kind of world. Most of a wave is Skitters: the seventh wave was then about 600 natives instead of 300, and the final assault about 1,800 instead of 900. The sizes are under the next entry.
- **Unconfirmed:** that three Skitters are worth one Forager. For that they have half the health and damage they had, 3 and 1.5, and each gives 1 organic material and 1 money, stone or timber. That Skitters are about half of a wave's threat, and two thirds in the Barrens. That Foragers are now one of the types picked for a wave, and the only one in the first two. That a Matriarch lets out 20 Skitters instead of 10. That small and fast natives count for less in a crowded gap, so that the larger numbers don't spill over to other ways sooner.

### Sizes differ more, crowds have shade, and limbs move faster
- **Why:** Evan wants more disparity between the units and simple shadowing that gives the swarm depth. Units felt sluggish, limbs swung very slowly, and it was hard to parse how big anything is next to the world.
- **Decided by Evan:** the Skitter is the most numerous native.
- **Result:** in `main`. Nothing about speed, damage, reach or routes changed.
- **Unconfirmed:** the wall as the measure: common natives and the player's small units are about half as tall as one, Skitters a fifth, and Hulks, Behemoths and Matriarchs look over it. All sizes (`size` in the data files), and that natives of a type differ by up to 12%. That the shade is darker the lower and deeper in a crowd one is, with the strength it has. That a blow is a quick strike right before it lands, instead of a swing that fills the wait between two.

### Maps have distinct levels, with ramps as the only ways between them
Steep slopes are impassable, and there are more distinct levels to build on, with clear areas of transition.
- **Why:** Evan's request. No reason recorded. It fits the mazing below.
- **Result:** in `main`, on every kind of world. Plateaus are completely level, borders between levels are cliffs, and brown ramps lead up one level. Scree slopes are gone. A map number gives a different map than before.
- **Unconfirmed:** plateaus of roughly 26 cells (32 on barrens, 22 on highlands), and more where neighbors are at the same level. Ramps of 7 by 8 cells, on about half of the borders where one is possible. That ground rising more than 0.6 within a cell is a cliff, while a ramp rises 0.3 to 0.45. That two levels at once is always a cliff. That ramps can be built on. That slopes which buildings make by flattening the ground never close the way. That there are fewer lakes on low ground than its height alone would give.

### Resources are denser and stand in the way of the swarms
**Changed for some units on 2026-12-28:** see "Units have four ways to move". Rock can also be used up now.

- **Why:** Evan's request. It fits the mazing below.
- **Result:** in `main`, on every kind of world. It changes "Deposits don't block anybody, except dense forest", and brings dense forest closer than the 18 cells under "Dense forests block movement".
- **Unconfirmed:** that rock outcrops stop the player's units as well, can't be built on and can't be cleared, while dense forest still can. That they also stand in the open instead of only beside cliffs, about three times as many cells as before. That a thin edge of loose rocks and trees stops nobody. That within 14 cells of the Town Hall only the starting deposits are in the way, and that these are solid and have 24 cells instead of 16. That outcrops don't stop shots. That natives clear the ground they settle on.

### Circles of walls can begin at the edge
An obvious option for circles and parts of circles, where the first click sets the edge and the second the center.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`.
- **Unconfirmed:** that it is a button that swaps the two clicks, with the key Q; that the center still comes first until the player changes it; and that a part of a circle takes a third click for its end.

### Walls are cheap, and other buildings upgrade them
- **Why:** Evan found that the resources didn't allow for good mazes. Walls must cost significantly less and be upgradeable through other buildings.
- **Result:** in `main`.
- **Unconfirmed:** a wall costs 1 stone instead of 5, so the 80 stone of a normal start buy 80 of them. The Stone Cutter upgrades all walls and towers at once, also those built later: Dressed Stone (+50% health, 60 money and 20 stone), Buttresses (twice the first health, 120 money and 50 stone) and Steel Core (two and a half times, 200 money and 100 stone). Walls look the same after an upgrade.

### Natives go for all buildings except walls
They are targets like the Town Hall, but at a lower priority.
- **Why:** Evan's request. No reason recorded. It replaces "buildings are only attacked where every way is closed".
- **Result:** in `main`. Natives turn to a building when it is much closer than the Town Hall, counting the way they have to walk. Once it is gone they go on. The route preview shows it and outlines what they attack first.
- **Unconfirmed:** that "lower priority" means a building seems 30 cells farther away than it is, so a long maze makes the buildings at its start more tempting. That a tower which is part of a wall counts as wall and is no target, because natives would otherwise break open every maze that has turrets; a tower that stands alone is one. That a building all behind walls is only reached by breaking in, like the Town Hall.

### Towers can be parts of walls, like turrets
- **Why:** Evan's request, after hearing that towers in a line of walls had become its weak points. It fits the mazing below.
- **Result:** in `main`. Towers are as strong as walls (replaced since: see "Towers are weaker than walls, each by its role"), and can be placed on a wall, finished or not. The wall closes up around them.
- **Unconfirmed:** that all three types can, that a tower next to a wall closes up with it in the same way, and that it costs its full price on top of the wall's. That a wall that stands keeps closing the way while the tower goes up, and that this needs no workers, like an upgrade. That lines of walls pass over towers, and that undo takes the tower off and leaves the wall.

### Policies have a window of their own
It shows at a glance what every policy does, and what is in force now.
- **Why:** Evan's request, for a more robust menu than the page of buttons.
- **Result:** in `main`. "Government" in [DESIGN.md](DESIGN.md) says how it works. It replaces the page of buttons at the Town Hall. The rules and numbers of the policies did not change then; for the numbers see "Policies and doctrines are small bonuses" above.
- **Unconfirmed:** that time stands still while it is open; F2, and the button at the top left; that orders and the faction's doctrines are in the same window; that it adds up all bonuses and previews a choice; and that a full government refuses another policy, instead of swapping one out.

### The game is geared toward mazing
The expected way to play is to lead enemies through a maze, so features and numbers are tuned for that.
- **Why:** Evan's direction. No reason recorded.
- **Follows from it (Unconfirmed):** leading natives a long way around should pay off more than closing the base completely. Stronger walls also make a closed base hold longer, so that has to be watched when balancing (#11).

### Walls can be drawn at any angle in steps of 5 degrees
- **Why:** Evan's request. No reason recorded. It replaces the eight directions that lines snapped to.
- **Result:** in `main`.
- **Decided by Evan:** walls still stand on the cells of the grid, so a slanted line is a row of small steps.
- **Unconfirmed:** that the angle shows beside the price, from 0 to 175 degrees as it lies on the map; and that a corner with Shift still follows the grid.

### Distances are only shown between walls and towers
The help that shows how what is being placed relates to buildings is limited to walls and towers.
- **Why:** Evan's request, to tighten it. No reason recorded.
- **Result:** in `main`. It narrows what "Planning shows the grid, the planned walls and the enemies' route" led to.
- **Unconfirmed:** that this goes both ways, so other buildings show no distances while they are placed, and walls and towers show none to them; and that unbuilt walls and towers count as well, which they did not before.

### Walls can be drawn as diagonals, circles and parts of circles
- **Why:** Evan's request, to improve the tools for drawing walls. No reason recorded.
- **Result:** in `main`. "Planning and building" in [DESIGN.md](DESIGN.md) says how each works.
- **Unconfirmed:** that a part of a circle is drawn from its middle in two steps, and not through three points; that lines snap to eight directions (replaced, see "Walls can be drawn at any angle in steps of 5 degrees"); that placing walls always starts with the line; the keys N, E and P, because L, C and A are buildings; and that the buttons take the last places of the Defensive page.

### Walls are stronger than units
A wall must hold longer than any unit that closes the way.
- **Why:** Evan's request, after natives broke the walls next to a squad instead of the squad. No reason recorded.
- **Result:** in `main`. In a closed base natives now go for the squad in the gap.
- **Unconfirmed:** a wall has 1000 health instead of 60, for the same price. That is just above the strongest squad with every health bonus (Maulers, 994). Buildings other than walls and towers kept their health, so they are weak points in a line of walls.

### The player's units are mobile obstacles
Units are vehicles and groups of individuals instead of single entities. Only very large ones, such as the Behemoth, are one creature, and they attack in large sweeps. Enemies stay swarms of single natives.
- **Why:** it lets the player rebuild the enemies' way during play. Enemies come in such large numbers that they can be swarms. This replaces "natives don't leave their route for units, so units don't change it".
- **Decided by Evan:** units close the way like a wall when they stand and open it when they walk. Squads come first, then vehicles, then the giant, and each step can be played before the next. The Behemoth's sweep must physically move the enemies it hits.
- **Result so far:** Maulers and Spitters are squads. Stalkers were too, but now stand alone, see "Units are mobile obstacles, or stand alone and are cheap". The vehicles (#29) and the giant (#30) followed on 2026-12-28, see "Vehicles close the way" and "The Behemoth sweeps, and the Strider walks over cliffs".
- **Unconfirmed:** all numbers of the squads: 8 Maulers, 6 Spitters and 4 Stalkers, standing 4, 3 and 2 cells wide, with their costs, health and training time; and that the Militia decree and the War College give one squad of Maulers instead of three Maulers. That a guarding squad has to stand for two seconds before it closes the way again. That a squad stands across the way natives take there, shortens its line to fit a gap, and that further squads continue the line. That your own units walk past a standing squad, and a building can be put where one stands, which moves it aside. That a standing squad doesn't go after natives. That a squad loses members with its health, and Menders bring them back. The Turn order on T.

### Native villages will become single buildings that do something
Each will send out units or have a function of its own. This will replace "Waves come from native settlements" and its villages of huts.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main` since 2026-12-28, see "Native buildings send the waves, and can be destroyed".

### Enemies and all units are modeled
- **Why:** Evan agreed to it as the next step after buildings and landscape.
- **Result:** in `main`. All seven natives, the seven abominations and the woodcutter have a model that walks and attacks or works.
- Replaced for the natives by "The natives are civilizations, and the player is the monster", and for the player's units by "The player's society is the cult of a monster god".
- **Unconfirmed:** all of their looks. Also that natives never wear metal while abominations have steel bolted on, and that the woodcutter is the worker's walker in green with a saw.

### Terrain, trees and water get art of their own
A first pass into the game, like the buildings.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. New trees, rocks, grass, reeds, pebbles and crags. The ground shows soil, loose stones, layers of rock and puddles, and lakes have smooth shores (since replaced, see "Nothing in the pixelated look is smoothed"), foam, and waves that follow the wind.
- **Unconfirmed:** all of the look, such as broad trees for loose ones and spires for dense forest, sandy shores, and lakes in a greener blue. Also that grass takes on the color of its world, which plain ground didn't before, and that colors are now sixteen per cell instead of eight.

### Walls must link
The pieces of a wall join up into one wall, whatever its shape.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. Walls link in all eight directions, already while they are planned.
- **Unconfirmed:** that they also reach out to towers and other buildings next to them, and that posts only stand at ends, corners and crossings.

### All buildings share one build animation
One generic animation for constructing any building, instead of one per type.
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`. Sites show a blue lattice of what is planned. Work fills it from the ground up, inside a scaffold with a welding head that only moves while somebody works.
- **Unconfirmed:** how it looks, and that upgrades use it too. In debug mode it doesn't show, because everything is built at once there.

### First models: walls, towers, a stand-in, the Town Hall and the worker
Evan asked for a first pass of each in the game, to check later and go on from there.
- **Result:** in `main`. Towers turn to their target. Each step of an upgrade adds a part to a tower: bone for damage, flesh for speed, and masts and an eye for range.
- **Unconfirmed:** how all of them look, that one stand-in with an icon on its roof serves every building without a model, and that models are made by scripts in `art/`.

### An upgrade keeps what was there, or replaces it with something grander
Each level of a building visibly builds on the one before. If a part is removed, something more visually impressive takes its place.
- **Why:** Evan found that the upgrades of the Town Hall lacked continuity, above all from Town Hall III to the Citadel.
- **Result:** in `main`. Evan approved the levels of the Town Hall.
- **Unconfirmed:** that this goes for all buildings, and that the Citadel and the Governor's Palace also build on Town Hall III, although they are alternatives to it in the rules.

### The worker is a walker driven by fluid power
A small two-legged machine with a driver and a crane, on which the pistons, hoses and fluid tanks show.
- **Why:** Evan picked it out of three drafts, and asked for it to be more overtly driven by fluid pneumatics.
- **Result:** in `main`. Evan approved it.
- **Unconfirmed:** the green fluid, and the claw of bone.

### Buildings look like colony machines that get grafted with native parts
The Town Hall starts as a clean machine, a landed ship turned into a seat of government. As it is upgraded, bone and flesh from the natives are built onto it.
- **Why:** Evan picked it out of four directions rendered in Blender ("B growing into D is cool"). No further reason recorded.
- **Not picked:** a painted frontier in the way of Warcraft 2, and a hall that is overgrown from the start.
- **Result:** in `main` for the Town Hall, walls and towers.
- **Unconfirmed:** that the style goes for all buildings and not only the Town Hall, and how each level looks.

### Three kinds of tower, with damage, speed and range as separate upgrades
A tower for single targets, one for crowds with low splash damage, and artillery with high splash damage but a minimum range. Every tower can pick upgrades for damage, speed and range, each on its own. This replaces "Towers can be upgraded up to Tower IV" and the tower part of "Upgrades branch after the second level".
- **Why:** Evan's request. No reason recorded.
- **Result:** in `main`: Gun Tower, Scatter Tower and Mortar, all in the build menu.
- **Unconfirmed:** the names; that all three upgrades can be had together, have three levels and can be worked on at the same time; that level III needs Ballistics; that the Mortar still needs Siegecraft, which no longer needs Ballistics; that more range leaves the Mortar's minimum range alone; that the Gun Tower is made of wood and the others of rock; that the Flame Tower became a Fire upgrade of the Scatter Tower; that a group upgrades those furthest behind first; and all numbers.

### The mouse orbits and zooms as before Warcraft 3's controls
Dragging with the middle button turns and tilts the camera again, and the wheel zooms towards the cursor. This replaces panning with the middle button under "The controls are those of Warcraft 3"; its orders and hotkeys stay.
- **Why:** Evan liked it, and the new controls went too far there.
- **Result:** in `main`.
- **Unconfirmed:** that Ctrl with the middle button now pans, and that the rest of the camera stays as it was with Warcraft 3's controls.

### The controls are those of Warcraft 3
**Evan's request**: a system in the style of Warcraft 3 with the same hotkeys. It replaces the keys under "Units take the orders Attack, Move, Stop and Hold", most of "Right-drag pans the camera, and right click is for Move", the number keys of the build menu, and WASD, Q, E, R and F for the camera. "Controls" in [DESIGN.md](DESIGN.md) lists all of them.
- **Why:** it is what Evan prefers.
- **How the keys were found:** from a copy of the game's default hotkey file and Blizzard's own list of commands, not from memory. Where a building here does the job of one there, it has that key.
- **Unconfirmed:**
  - Space still pauses, though in Warcraft 3 it goes to the last alert, because pausing is central here. Enter goes to the alert.
  - Which buildings count as each other's counterpart, and the keys for what Warcraft 3 doesn't have. So the Mortar has O, because C, the Cannon Tower's key, is the Stone Cutter's.
  - Right-drag still moves the camera, but only while a right click has nothing to order. Otherwise a slip of the mouse would swallow orders. (Replaced on 2026-12-28 by "Right-drag always moves the camera".)
  - The build menu keeps its three pages and stays open while nothing is selected. Warcraft 3 has one page, and only for workers.
  - Walls go on after a click without Shift; other buildings don't. Towers do too since later that day, see "Towers go on being placed until the player stops".
  - (Replaced on 2026-12-30 by "Cancel and Back are never the same button", as far as training, upgrades and research go.) Esc takes back training, upgrades and research, but never removes an unfinished building as it does in Warcraft 3, and X must be pressed twice, both because of "Upgrading a tower must never cost a tower".

### Upgrading a tower must never cost a tower
Evan upgraded towers and they were gone. The Demolish button showed a hammer, sat right below the upgrades and worked on the first click, and Flame Towers set the wooden towers beside them on fire.
- **Result:** Demolish has a different picture and asks for a second click, and the player's own shots no longer light buildings.
- **Unconfirmed:** both of these answers, and that one of the two is what happened. The upgrade itself never removed a tower in tests.

### Zooming out shows the clouds that bring the rain
The player can zoom out far enough to see the clouds themselves above the map.
- **Why:** Evan's request. It replaces the pick, under "Weather moves across the map", that clouds are never drawn.
- **Result:** in `main`.
- **Unconfirmed:** that clouds only show above the height where the camera used to stop, so that they never hide the battle closer in; how far out the camera goes (the whole map); how high and thick the clouds are; and that rain clouds are dark and others white.

### The game teaches with a linked handbook, like Stellaris
Hyperlinked documentation, shown in a modal window. This is **Evan's request**, with Stellaris as the example for how the game instructs the player.
- **Why:** Evan finds the way Stellaris does it excellent.
- **Result:** in `main`, with an article for everything that has a data file and written ones for the rules.
- **Unconfirmed:** that articles about types are made from their data, so that they can't go out of date; that names become links by themselves; F1 and the ? button; that time stands still while it is open; that messages point to an article when something is new; and that First steps opens the first time the game is started.

### The game borrows its ways from a few models
Evan likes these as references: Warcraft 2 and StarCraft 1 for the interface, They Are Billions for the missions, FTL and Slay the Spire for the sector map, Civilization for policies and doctrines, and Stellaris for instruction.

### A campaign is a run of its own: thirteen worlds, three charters
A campaign takes five to about ten expeditions and then ends, won or lost. Within it the faction keeps its worlds, stockpile, doctrines and infrastructure. (#19, #12)
- **Why:** it puts the 4X part (a sector, expansion, a stockpile) around the roguelike part (losing for good, picks that differ each time), as Evan described the overall flow.
- **What carries over** is mostly options and trade-offs rather than strength, so that later worlds stay hard. Nothing carries over from one campaign to the next.
- **Losing a world** costs the cargo and one of three charters, not the campaign. This replaces "one map, one life" from the core pillars.
- **Not picked:** held worlds that keep running or get attacked. (Since replaced for attacks, see "New worlds are explored, and held worlds can rise up and be lost".) They would pull the player back to maps that are finished.

### Resources move to and from orbit with a Launch Pad
Only the four that are stocked, 100 at a time, for a fee. What is in orbit is safe. (#12)
- **Why:** it makes orbit a real place in a level: saving up there competes with defending now. A cargo limit keeps a rich faction from skipping the start of a world.

### Missions say what wins a world, and projects end branches of the tech tree
Survive, finish a project, or export. Starting a project calls the final assault. (#18) Projects are gone since "Nothing skips a step of the way up".
- **Why:** the suggestion in #18. The player picks how and when to win, and waves that keep growing make stalling pay less.

### The tech tree is fixed and starts over on every world
(Since changed in a campaign, see "The faction keeps one technology after every world".)
Fifteen technologies in the branches Arms, Flesh and Colony. (#17, #5)
- **Why:** planning is the core of the game, and random picks could withhold an answer the player needs. The chance of a roguelike is in worlds, waves and doctrines instead.
- Research happens in a Laboratory, one technology at a time in each.

### The Town Hall governs with policies and orders
Policies give and take until they are taken back, orders work at once. They stay within a world, and doctrines are their counterpart for the faction. (#15)
- **Why:** trade-offs that can be switched are choices, while plain bonuses would only be something to buy.

### Upgrades branch after the second level
A Tower II becomes a Tower III and IV, a Mortar or a Flame Tower, and a Town Hall II a Town Hall III, a Citadel or a Governor's Palace. (#16, #14) For towers this was **replaced** later that day by "Three kinds of tower, with damage, speed and range as separate upgrades".
- **Why:** the role of a building stays readable, and its footprint and so the enemies' ways don't change. Exclusive ways make a choice of it.
- Tower IV, the Mortar and the Flame Tower must be researched. That changes "Towers can be upgraded up to Tower IV".

### A building's actions follow from its parts, plus repair and targeting
**Repairs changed on 2026-12-28:** see "Repairing takes a worker".

There is no separate list of actions in data files. (#13)
- **Why:** a building that trains can always train, so a list could only disagree with the parts.

### Short supplies weaken the settlement, but nobody dies
(#4)
- **Why:** it matters at once and can be repaired. Units that die or leave would turn one lost Habitat into a lost run. Settlers don't count towards the population; only units do.

### Every further Market brings in less
(#6, #11)
- **Why:** income snowballed. Supplies come from Habitats, without such a limit, because they cost space that must be defended.

### The enemies are natives, and there are seven types
The Zombie is now called Forager. Its id in the data files is still `zombie`. (#2, #7)
- **Why:** the setting. Drops follow Evan's rule for base enemies, and grow with the type.

### Special behaviors are parts that never change the way
Armor, shooting, mending, bursting and broods. (#8)
- **Why:** the route preview must stay true, so natives do what they do on their way.

### Up to 2000 natives at once
**Replaced on 2026-12-30** by "Up to 3,000 locals at once".

More than 600 take turns moving, each with longer steps. (#9)
- **Why:** 2000 is what a slow test machine still handled. Threads made it no faster in GDScript. More would need C# or C++.

### Crowds spill over by a rule, not by pushing
A native changes its way because of its lane and the size of the wave, never because of who stands there. This replaces "Crowded gaps don't spill over to other routes in the first version". (#22)
- **Why:** the preview can show it.

### Cliffs stop direct shots, and climbing weakens hand-to-hand attacks
This completes what "Height doesn't affect combat yet" left open. (#24)
- **Why:** both suggestions in #24 make terrain matter, and both only depend on the map, so they can be shown and planned. Lobbed shots give a way around cliffs.

### Fire starts from Flame Towers and Bloats, and burnt forest is gone
(Later that day changed to Scatter Towers with the Fire upgrade instead of Flame Towers.) It follows materials, wind and rain. Everybody is hurt by it. (#27)
- **Why:** fire is a weapon that can turn on its owner. Natives don't avoid it, so that the preview stays true. Forest doesn't grow back, as cleared forest doesn't. A fire jumps one cell at most, so that a firebreak can be planned.
- Weather now affects the rules, through fire only. That extends "Weather moves across the map", which said it only changes how the game looks.

### Waves are made by rules from the seed and the danger
Instead of a list of five waves. The preview still shows the next one. (#11)
- **Why:** worlds, missions without an end, and danger need waves of any number.

## 2026-12-23

### Units take the orders Attack, Move, Stop and Hold
- **Status:** the keys were replaced on 2026-12-27, see "The controls are those of Warcraft 3", which also added Patrol.

Selected units show these four as buttons, in place of the build menu.
- **Why:** Evan's request, as the standard starting points. More can follow.
- **Result:** in the game, for every unit. This completes #3 and adds to "Right click sends workers to the closest work": Barracks units can be sent now too.
- **Unconfirmed:** the keys, K, M, P and O, because A, S and H are taken; that Move doesn't stop to fight, also with a right click; that a right click on a zombie attacks it; that Attack on a spot fights whatever comes near on the way; that units guard the spot where Stop or an attack leaves them; that workers and woodcutters told to stop or hold take no work until their next order or until their building's flag moves; that workers get a Build button for the build menu; and that walking buildings don't have these buttons yet.

### Everything is made of shared parts and materials
Terrain, trees, rocks, huts and enemies follow the same principle as buildings and units. Everything names a material with properties, so that rules can depend on those. This extends "Buildings and units are made of shared parts".
- **Why:** Evan wants one library of building blocks for everything, and fire later on that spreads through trees and stops at rocks (#27).
- **Agreed:** one material per thing; what is scattered are types with parts, at most one per cell; dense forest is ground with dense trees on it, no longer a kind of ground.
- **Result:** in the game (#26). Nothing plays or looks different yet.
- **Unconfirmed:** what each thing is made of (Tower I and the Forestry Station wood; walls, Tower II and III and the Barracks rock; Tower IV and the other buildings metal; units and zombies flesh; huts wood; scree and cliffs rock; mire soil), and the fire numbers of wood and flesh, which nothing uses yet.

### Detailed rules live next to the files they are about
The main `CLAUDE.md` has the rules for everything and says where the others are. Folders such as `scripts/units/` have a `CLAUDE.md` of their own, for example on how to build a unit out of the shared parts. The ideas behind the rules stay in this log.
- **Why:** Evan wants the instructions for a kind of work to be where that work happens.
- **Unconfirmed:** which folders have one.

### The rules for agents live in CLAUDE.md
Claude Code loads it at the start of every session in this repository. It points to this log and lists the rules that apply to every change.
- **Why:** Evan wants the agents who build things to follow the rules.
- **Unconfirmed:** the checklist to go through before every push, and asking for a design first only for new systems and core mechanics.

### Right click sends workers to the closest work
With workers selected, a right click moves them and gives them the work task closest to it.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game, for workers and woodcutters. Barracks units still can't be sent (#3).
- **Unconfirmed:** "closest" is measured from the click; a site within 8 cells is taken straight away, and otherwise they walk to the spot first; all selected workers go to the same site; woodcutters clear a forest only if the click is on it, so that a barrier is never opened unasked; and a worker sent to a spot without work leaves it again if there is work elsewhere.

### Forestry stations train woodcutters, who clear dense forest
- **Why:** Evan's request, in answer to whether dense forest should stay a permanent barrier. It replaces "they can't be cut down" under "Dense forests block movement".
- **Result:** in the game. The Timber Harvester has become the Forestry Station, and still harvests the trees around it.
- **Unconfirmed:** that the Timber Harvester became the station, rather than there being two buildings; that woodcutters only clear around their station's flag, once the player puts it on a dense forest, so that they never open a barrier unasked (since 2026-12-28 only those trained after that, see "A moved flag only counts for units trained after it"); that cleared forest doesn't grow back; and the numbers: 40 money and 1 supply for a woodcutter, 4 seconds and 2 timber per cell, 4.5 cells around the flag.

### Several things can be selected at once
A double click selects everything of the same type that is in view. For buildings the level has to match too.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game.
- **Unconfirmed:** dragging a box selects what is in it, your units before buildings before zombies; Shift adds or takes out; those three don't mix; unfinished and finished buildings count as different; a group acts together (upgrade, train, demolish, right click), but only one of a single type and level can upgrade or train; the range is only shown for a single tower.

### The world looks finer, but cells keep their size
Colors and hills are drawn at a higher resolution, and the exact cells only show while planning.
- **Why:** Evan wants smaller voxels, so that the world looks higher resolution. Smaller cells in the game itself would also change the size of every building, gap and range.
- **Result:** in the game.
- **Unconfirmed:** reading the request as being about looks only, eight pixels per cell, and that the faint checkerboard is gone outside of planning.

### Dense forests block movement
There are more trees, and where they stand dense nobody gets through.
- **Why:** Evan's request.
- **Result:** in the game.
- **Unconfirmed:** that they stop enemies as well as the player's units, that nothing can be built in them, that they can't be cut down (replaced: woodcutters can clear them), and that there are none within 18 cells of the Town Hall.

### A main menu, and a debug mode with emitters and batches
The game opens on a menu. Debug mode, entered from there, lets the player place enemy emitters and send batches of enemies on demand.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game.
- **Unconfirmed:** the title "Quadrillions" on the menu; that in debug mode the waves start turned off, the Town Hall can't fall, and costs are the same as in a normal run; that batches come from the emitters, or from the settlements if there are none; and the rates and sizes to choose from.

### Debug mode builds instantly
In debug mode, building and upgrading buildings and units is instant.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game.
- **Unconfirmed:** that research is instant too, because it holds back upgrades and units; that it also works while paused and without workers; that costs, supplies and needed research stay (replaced on 2026-12-30: debug mode is free and unlocked); and the button that turns it off.

### Weather moves across the map
Maps of clouds, rain and wind change over time in a believable way: the wind carries them, and hills and lakes shape them. For now they only change how the game looks. Clouds block light, it rains, and trees sway with the wind.
- **Why:** Evan's request. "Right now" suggests that weather may affect play later, so the numbers can be read by the game as well as drawn.
- **Result:** in the game (#25).
- **Status:** since 2026-12-27 wind and rain also affect fire (Unconfirmed). Zooming out also shows the clouds since then.
- **Unconfirmed:** how often it is cloudy and rains, how dark clouds make it, that the clouds themselves are not drawn, that weather stands still while paused, and that there is no sound or wet ground.

### Waves come from native settlements
**Changed on 2026-12-28** by "Native buildings send the waves, and can be destroyed".

A new map layer looks for places with many resources around them, or flat land close to water, and puts native settlements there. Waves start from them instead of from the edges of the map.
- **Why:** Evan's request. It also fits the story, in which the natives are where the abominations come from.
- **Result:** in the game.
- **Unconfirmed:** three to five settlements per map, that waves start from the nearest one and use more as the run goes on, that nothing can be built on a settlement, and that settlements can't be attacked.

### More time between waves
- **Why:** Evan's request. No reason recorded.
- **Unconfirmed:** the times: 60 seconds before the first wave (was 20), 120 between waves (was 45) and 180 before the final one (was 105).

### Towers can be upgraded up to Tower IV
Each level has more damage, range and health. **Replaced** on 2026-12-27 by "Three kinds of tower, with damage, speed and range as separate upgrades".
- **Why:** Evan wants towers to be upgraded, and asked for levels up to Tower IV.
- **Result:** in the game.
- **Unconfirmed:** the numbers in `tower_2.tres` to `tower_4.tres`, that Tower IV fires faster, and that every tower is upgraded on its own, with no workers and without needing a Town Hall level.

### A selected building offers only its own actions
The build menu and its keys are gone while a building is selected. Towers have no upgrades yet, so for now they show only Demolish and Cancel.
- **Why:** Evan pointed out that build commands make no sense on a selected tower, which should present only upgrades.
- **Unconfirmed:** the same goes for every other building, including walls and unfinished ones.

### Shots from high ground reach further
How much further depends on how far the target lies below the shooter, so a tower on a hill outranges one on level ground.
- **Why:** Evan wants the height of a tower to count, relative to the terrain.
- **Result:** in the game, and the range outline shows the real area.
- **Unconfirmed:** 10% per unit of height (25% per level), that shooting uphill has no penalty, and that Juggernauts and Spitters get it as well as towers.

## 2026-12-22

### Every run is played on a new, bigger map made from layers
The map is 192 cells per side instead of 64. Height, ground, deposits and spawns are layers that read each other, made by algorithms from a number that can be played again.
- **Why:** the streams of enemies need room and terrain to show, and algorithms can make interesting playing fields.
- **Result:** in the game (#23).
- **Unconfirmed:** all the settings in `resources/map_data/standard.tres`, such as five levels of 2.5 and how common cliffs are. Waves came from the north until settlements replaced the spawns on 2026-12-23.

### Buildings flatten the ground at its median height
A building's plane is the median height of its area before the flattening, and the ground around it slopes back.
- **Why:** Evan's rule for how buildings sit on uneven ground.
- **Unconfirmed:** the slope is three cells wide, the ground comes back when a building is removed, and it is flattened when the site is marked rather than when the building is finished.

### Flattening can't cut through cliffs
- **Why:** cliffs stay walls the player can rely on.

### Every enemy has its own lane
This makes streams wider, and the preview can still show them.
- **Why:** on big maps every stream narrowed to a line. Crowds that push each other would look more like water, but the preview couldn't predict them exactly (#22).

### Height doesn't affect combat yet
- **Status:** replaced for range on 2026-12-23, and for the rest on 2026-12-27.

### Building can be undone
Ctrl+Z takes back what was placed or demolished.
- **Why:** Evan asked for it as urgent. No reason recorded.
- **Result:** in the game, with redo on Ctrl+Y.
- **Unconfirmed:** that it covers placing and demolishing but not training, upgrades or orders, that a wall line is one step, and that a demolished building only comes back at once within 10 seconds of game time (so that undo isn't a free instant gate).

### Workers build walls and towers, and those go up fastest
The Town Hall trains workers, who build walls and towers. Walls and towers build significantly faster than Civic and Military buildings.
- **Why:** no reason recorded.
- **Result:** in the game. Workers put up every building, not only walls and towers.
- **Unconfirmed:** a run starts with three workers, workers pick their own work, a site blocks nobody until it is finished, and all costs and times.

### The Town Hall can be upgraded, starting with money and population
The first upgrade raises the money it brings in and the population it supports. More kinds of upgrade come later, and the Town Hall will be the way to broader government action.
- **Why:** Evan wants basic functions on the buildings now, and the rest planned in more detail first.
- **Result:** the Town Hall has three levels, and every unit now takes up supplies, so that the population matters.
- **Unconfirmed:** the number of levels, their costs and amounts, and that every unit takes up one supply.
- **Status:** other upgrades and government were added on 2026-12-27 (Unconfirmed).

### Buildings offer actions that fit them, and towers can be upgraded
- **Why:** no reason recorded.
- **Status:** started on 2026-12-23, see "A selected building offers only its own actions" and "Towers can be upgraded up to Tower IV". The rest was added on 2026-12-27 (Unconfirmed).

### Progression is a tech tree within a level and captured worlds between levels
A direction rather than a settled design. Within a level, the player advances through a tech tree that can also drive the missions. Between levels, they build infrastructure and capture worlds, with a faction economy above the single world and structures that move resources to and from orbit.
- **Why:** it puts the overall flow between a 4X game and a roguelike.
- **Status:** a first version was designed and built on 2026-12-27 (Unconfirmed).

### Enemies flow to the Town Hall like water down a drain
Enemies follow a flow with momentum, shaped by walls and terrain. Spawns are named places on the map, and each enemy type has its own seed. This replaces every enemy taking the engine's path.
- **Why:** Evan wanted paths that look like fluid pulled down a drain. Literal gravity would leave enemies orbiting or stuck behind walls, while a flow always leads to the Town Hall or to something to break.
- **Result:** in the game (#20).
- **Unconfirmed:** the two kinds of terrain (mire and scree) and where they are, where the West and East spawns are, and how strongly the seed and momentum bend the paths. Native settlements replaced these spawns on 2026-12-23.

### Path seeds are new each run and shown in the preview
- **Why:** the player can't memorize one perfect maze, but can still plan, because the preview shows the real result.

### Walled-in enemies break through the weakest point
Sealing the base off completely is allowed.
- **Why:** it behaves like water through a dam.
- **Unconfirmed:** the weakest point is judged by full health, not by damage taken, so that the preview stays true.

### Crowded gaps don't spill over to other routes in the first version
- **Why:** the preview couldn't predict it. The idea is kept as #22.
- **Status:** replaced on 2026-12-27 by a rule the preview can show.

### Buildings and units are made of shared parts
Since extended to everything: see "Everything is made of shared parts and materials".

What a building or unit can do is a list of abilities in its data file, and any mix is allowed.
- **Why:** it allows unusual combinations, such as buildings that walk and attack, and a new ability doesn't add settings to every type.
- **Result:** the Juggernaut, the first walking building.
- **Unconfirmed:** its name, cost and stats, and that a walking building is off the grid until it arrives.

### Military buildings train units
Training started with the Barracks, and further factories come later (#1).
- **Unconfirmed:** the Mauler and the Spitter are placeholders until the abominations are designed (#2; a first set was added on 2026-12-27). Zombies don't leave their route to fight units, which keeps the route preview true.

### The build menu has Civic, Military and Defensive pages
Civic holds buildings like the Town Hall, Military the Barracks and factories, and Defensive walls and towers.
- **Unconfirmed:** the Stone Cutter and Timber Harvester are Civic.

### Right-drag pans the camera, and right click is for Move
- **Status:** right-drag always pans again since 2026-12-28, see "Right-drag always moves the camera".

A right click without dragging is kept for ordering units to move (#3).

### Planning shows the grid, the planned walls and the enemies' route
- **Why:** paths change with every building, so the player must be able to build relative to other buildings. Walls were hard to predict and the grid hard to sense.

### The setting is rim worlds of an expanding sci-fi society
The settlers use organic parts from the native populations to build grotesque abominations that protect the new settlements. This idea guides later units, enemies and names.

### There are five resources, and enemies can drop all of them
- **Status:** supplies no longer drop since 2027-01-01, see "Killed locals don't raise the supplies any more". Intelligence is a sixth resource.

Money, stone, timber, supplies and organic material. Drops scale with the enemy type. Base enemies always give organic material and a little of one other resource.
- **Why:** the player should not easily run out.
- **Unconfirmed:** supplies are a limit on population, not something that is spent (#4). Deposits never run out. Evan decided on 2026-12-28 that they will (#39).

### The interface follows Warcraft 2 and StarCraft 1, with original art
- **Why:** Evan has always liked that style. All art and the font are our own, with nothing taken from those games.

### The camera can go from overhead down into the action
It rotates, tilts and zooms down to eye level.

### Pausing stops time but not planning
While paused, the player can still build and move the camera.
- **Why:** planning while paused is central to the game.

### Enemy types and waves are data files
Enemies share behaviors instead of each type having its own class.
- **Why:** new types are easier to add, and it suits large swarms.

### No joystick support
- **Why:** Godot's joystick search delayed startup by about 40 seconds on Evan's PC, and the game doesn't use joysticks.

### Work goes straight into `main`
Every change is pushed to the private GitHub repository.
- **Unconfirmed:** new systems and changes to core mechanics start with a short design to discuss.

## Before this log (by July 2026)

These come from the original design documents.

### Where you build is the maze
There are no fixed lanes. Buildings shape the enemies' paths, so every building matters twice.
- **Why:** this is the game's original hook. See "Core pillars" in [DESIGN.md](DESIGN.md).

### The engine is Godot 4
- **Why:** its files are plain text, it handles large numbers of units cheaply, and it is free. See [TECH.md](TECH.md).
