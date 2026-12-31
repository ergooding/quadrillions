# The in-game handbook

The model is Stellaris: articles that link to each other, in a window over the game. How it plays is under "The handbook" in [DESIGN.md](../../DESIGN.md).

- **A new type needs nothing here.** `Handbook` makes an article for every data file in its `FOLDERS`. A new folder of types gets a line there, and a part of `HandbookTexts.create`.
- **A new [part](../abilities/CLAUDE.md)** of buildings, units or natives gets a line in `HandbookTexts._numbers`.
- **A new unit or native gets a story**, `story` in its data file, in the voice below.
- **A new rule** gets a written article in `resources/handbook/`, or a place in one that is there. Say what it means for the player, keep it short, and leave out numbers that are in data files.
- **Links make themselves.** List other words for an article in `words`, exactly as written, plurals included. Avoid words that also mean something else.
- **Names must be unique** over all types and articles, because they are what links go by.
- When something can surprise the player, point to its article with `HUD.suggest`, which tells it once per run.

## Words

**Players read "locals", never "natives"**: in messages, tooltips, the Handbook, stories, `DESIGN.md` and the README. One of them is "a local". For what is theirs, write "a settlement of the locals" where "local" alone could mean "nearby". Code, data ids and notes for developers may keep `native`. Why: "The enemies are called locals" in [DECISIONS.md](../../DECISIONS.md).

## The voice

Everything that is told in the game, and not explained, has one narrator: **a devout, overworked quartermaster of the cult who finds all of it completely normal.** They write notes for a ledger. Why: "The game is told by a quartermaster" in [DECISIONS.md](../../DECISIONS.md). Evan picked it by this example:

> Sergeant-Penitent Oss was fitted with the Holy Piston during his lunch, which he was permitted to finish through the new mouth. He has since eaten two gatehouses, a bell and most of a choir in the God's name, and complains that the bell repeats on him. When the arm seizes, warm it gently and tell him he is still handsome. The last man who didn't is in there with the choir.

- **Horror, faith and jokes share their sentences.** Grim devotion, a body gone wrong and something absurd happen in the same clause, never one after the other.
- **Nobody in it knows that it is funny or awful.** No winks, no exclamation marks, no "gruesome" or "hilarious". The narrator worries about lunch, manners, laundry and stock.
- **Be exact.** A person with a name and a church rank, a number, an object. "Two gatehouses, a bell and most of a choir", not "many buildings".
- **It says something true** about how the unit fights, moves or looks, so that it could be about no other.
- **Often it ends in practical advice**, and the last line goes one step further than one expects. Not every time in the same way.
- **Three to five sentences**, polite and a little old-fashioned. The people come back in each other's stories: look for a name in the data files before you make one up.
- **The locals are people, never savages.** The narrator admires them, because they are skilled, polite and organized, and cannot see why they object. The joke is always on the cult.
- No sexual violence, and nobody who could be a child gets hurt. Names, ranks and phrases are our own, not from other games, films or books.
- **What explains the game stays plain**: descriptions, numbers, tooltips, messages and the articles on how to play. A player must never have to decode a joke to learn a rule.
- Look at the links that a story gets. A word such as "wave" turns into one, and can point to the wrong thing.

### Comms lines
What the quartermaster says out loud, through the [comms](../comms/CLAUDE.md), is the same person but much shorter. The rules above about three to five sentences and jokes in every one are for the stories. Evan found the first notes too long, and that they read like a language model.

> We need stone.
> The Quarrier licks each rock first. Let him.
> Your workers do the building. Don't help. We lost a man to the east corner.

- **Two or three lines, up to about 80 letters each.** Each says one thing.
- **One joke at most**, and a step without one is fine. The first line says what is going on.
- **Plain, short sentences, as spoken.** No "X is made of Y and Z", no lists of three, no "which I call", and no clever last sentence that sums it up.

What is said after a research (`remarks`) goes further, because Evan wants those quips a bit more ominous, with the puns of a horror host:

> It's to die for. There's a list by the door, and you're on it.
> Canon Bartle keeps everybody in stitches. Some have asked to be let out.

- **Most are a grim pun**: a worn phrase about death, bodies or graves that turns out to be meant literally. The second sentence makes it worse.
- **It stays the quartermaster**, who says it without noticing the pun. No cackling, no exclamation marks, no greeting the audience.
- **Keep some that say what the research does**, and some that are only quietly wrong ("Something down there knocks at six"), so that the puns don't wear out.
- A phrase is used for one technology only.
