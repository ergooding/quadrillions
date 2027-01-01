# Size categories

How large everybody should look, in seven categories. The names are Evan's. **The ranges, the way of measuring and the placement of each type are Claude's suggestion, not confirmed yet.** Nothing in the game follows them so far: this is a target to build models against.

![Silhouettes of the units and locals in use, sorted by category and to the same scale](images/size-categories.png)

## The categories

A size is **the longest side of the body, in cells**: its height, width or length, whichever is the most, as it stands at rest, with everything it carries. A cell is one square of the building grid. A Wall is one cell wide and about one and a half high.

| Category | Longest side, in cells | In meters, if a Worker is 1.8 m tall | Beside a Wall |
|---|---|---|---|
| **Tiny** | Under 0.75 | Up to 1.1 | Less than half as high |
| **Small** | 0.75 to 1.3 | 1.1 to 2 | Can't see over it |
| **Medium** | 1.3 to 2 | 2 to 3 | About as high |
| **Large** | 2 to 3 | 3 to 4.5 | Looks over it |
| **Huge** | 3 to 5 | 4.5 to 7.5 | Two to three times as high |
| **Gargantuan** | 5 to 8 | 7.5 to 12 | Longer than five Walls in a row |
| **Behemoth** | 8 or more | 12 or more | Would step over it |

- Each category is about one and a half times the one before, so that the difference shows from the usual camera.
- What is exactly on a line belongs to the larger category.
- Locals of one type differ by 5 to 20% (`variety`). The category is that of the average one.

## Who is where today

**Since 2027-01-01** the locals' strong ones are larger than in this table: heavy troops by a fifth and war machines by a third, and a giant in every civilization, about 6 cells tall, fills Gargantuan. Raiders and pikemen are Medium. The Revenant and the Impaler are back, with new models.

Measured from the models at rest, times the `size` in their data files, on `main` at 55ccafc. The number is the longest side in cells. Those in brackets are set aside ([#54](https://github.com/ergooding/quadrillions/issues/54)).

| Category | The player's | The locals' |
|---|---|---|
| **Tiny** | | Light troops: Runner, Scout, Skirmisher (0.6) |
| **Small** | Marksman, Stalker, Worker, Quarrier (1.2), Woodcutter (1.3), (Mauler 1.1, Spitter 1.2) | Archer, Crossbowman, Machine Gunner, Fusilier (0.8 to 0.9), Oil Bearer (0.9), Powder Carter, Field Medic (1.0), Physician, Surgeon, Gas Carrier (1.1), Man-at-Arms (1.2), Spear Guard (1.3) |
| **Medium** | Breaker, Warden (1.5), Grinder (1.9), (Bulwark 1.4, Martyr 1.5, Lure 1.6, Revenant 1.7, Mender 1.8) | Throwers: Grenadier, Quarryman (1.4), Discus Thrower (1.5) |
| **Large** | Juggernaut (2.3), Strider (2.4), Juggernaut II (2.7), (Impaler 2.2, Lobber 2.2) | Steam Walker (2.8), Bronze Automaton (2.9) |
| **Huge** | Siegebreaker (3.2), Living Bastion (3.3), Ravager (3.9), Walking Citadel, Worldbreaker (4.2), (Behemoth 4.5) | Knight (3.2), Steam Tank (4.3), Covered Ram, Sun Mirror (4.7) |
| **Gargantuan** | Leviathan (6.2) | |
| **Behemoth** | | |

- Mauler, Spitter and Bulwark are squads. The size is that of one member.
- **Woodcutter and Spear Guard** are just under the line to Medium (1.26), the second because of its spear.
- **The Knight** is just over the line to Huge, while the other heavy troops are Large. A tenth smaller, it would be Large too.
- **The unit Behemoth** is Huge, not a Behemoth. If it comes back, it or the category needs another name.

## What is missing

1. **Behemoth is empty on both sides.** Nobody comes close to 8 cells: the largest is the Leviathan with 6.2, and much of that is its tail.
2. **Gargantuan has only the Leviathan**, which comes at the very end and only one at a time. The locals have nobody larger than their war machines (4.7).
3. **Huge has no unit that the player can train.** The only ones are the last forms of the Juggernaut, one at a time. The Behemoth that is set aside would fill this.
4. **Large is thin for the player**: the Strider, and the Juggernaut, which is built. Lobber and Impaler are set aside.
5. **Tiny has nobody of the player's.** That may be right, since the swarm belongs to the locals.

Small and Medium are well filled on both sides.

## Body and strength

The game already has seven sizes of another kind: how many Gun Towers somebody is worth ("Sizes" in [DESIGN.md](../DESIGN.md#sizes), `size` in `resources/combat/`). Health, damage, prices and the gaps that locals need follow from those, and not from how large the model is. The two scales line up one to one:

| Category | Strength it would stand for | Worth in Gun Towers | Gap a local needs today |
|---|---|---|---|
| Tiny | small | 1/100 | One cell |
| Small | small-medium | 1/50 | One cell |
| Medium | medium | 1/10 | One cell, likes two |
| Large | medium-large | 1/5 | One cell, likes two |
| Huge | large | 1 | Two cells |
| Gargantuan | large-huge | 5 | Three cells |
| Behemoth | huge | 10 | Three cells |

**The locals fit almost perfectly:** all but the Knight look as large as they are strong. **The player's strongest look too small:**

| Type | Looks | Is as strong as | Difference |
|---|---|---|---|
| Worldbreaker, Walking Citadel | Huge | Behemoth | Two too small |
| Leviathan | Gargantuan | Behemoth | One too small |
| Siegebreaker, Living Bastion, Ravager | Huge | Gargantuan | One too small |
| Strider, Juggernaut II | Large | Huge | One too small |
| Warden | Medium | Small | One too large, because of its shield and helmet |
| Knight | Huge | Large | One too large, barely |
| (Mender, Revenant) | Medium | Large | One too small |
| (Lure) | Medium | Small | One too large |

A Worldbreaker is worth ten Sun Mirrors and is smaller than one. Making the last forms of the Juggernaut larger would fix this and fill the two empty categories at once.

## Open

- Whether the ranges are right.
- Whether body and strength should always be the same category. Then the seven names could replace the names of the strengths, in the tables and in the handbook, which now says "very large" and "colossal".
- How much room the largest take. A Juggernaut stands on two by two cells in all its forms, and a body of 8 cells or more doesn't fit there, nor through a gap of three.
