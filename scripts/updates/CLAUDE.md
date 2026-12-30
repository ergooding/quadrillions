# Updates

`Updates` is an autoload that looks for a newer release when the game starts, and `UpdateSlip` shows it beside the main menu. How it works is under "Releases" in [TECH.md](../../TECH.md).

- **It never gets in the way.** Starting doesn't wait for it, and a check that fails says nothing. Only what the player asked for may show a problem.
- **The player decides.** Nothing is downloaded or installed without a click, and the game never restarts during a run.
- **It sends nothing about the player**, not even which version they have.
- **Nothing is run that wasn't checked**: the address must be in our releases, and the file must have the SHA-256 that GitHub gives for it.
- **An installed version must be able to install the next one.** Its code can't be changed afterwards, so what it relies on has to stay: see the list in TECH.md. Test an update with a real Windows build before a release that changes anything here or in `release/build.sh`.
