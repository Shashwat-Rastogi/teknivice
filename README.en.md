# Teknivice

**Stack your wall, dial in the sound, bring the crowd.** An open source, single-player free party mod for GTA VI. Teknivice = teknival + Vice City.

[Version française](README.md) (the main documentation is in French; issues and pull requests in English are welcome)

![A free party in a clearing at night](docs/images/jeu_ouverture.jpg)

> **Inspired by [Pose ton son](https://posetonson.com)**, a free party game you can play for free in your browser, also in English. This mod would not exist without it: if you like the idea, go play it first. The two projects are separate, and no code, 3D model or image was taken from it.

> **Early days.** Free mode and the speaker walls run in game. The first story chapter and career mode are coded and tested outside the game, not played yet.

## What it does

- 15 speaker models, inspired by real gear or made up, stacked into 6 walls.
- A night that unfolds: soundcheck, opening, build-up, peak, sunrise. Lights, smoke, volume, crowd and clock follow.
- A DJ who mixes on the kick, and a front-of-house booth facing the wall.
- Moving heads, lasers, strobes and projection mapping synced to the kicks.
- Your own music, or the game's radio if you add none.
- A first story chapter: the infoline calls, you find the party, lend a hand four times and leave with two old speakers.
- Career mode: a crew kitty in dollars, respect earned by doing things right, neighbours, police, and a wall that grows.

## Where it is going

A real story mode. You get a text, find your first party, and leave wanting to throw your own. Then you earn money, tune your rig by ear, buy a van, run a bar, build a crew and set up in ten different kinds of places. Only that first party is coded so far. Playing with friends is a hope for later: the mod is single-player and local today.

See the [roadmap](docs/feuille-de-route.md), the [story](docs/histoire.md), the [idea box](docs/idees.md) and the [multiplayer notes](docs/multi.md) (in French). Ideas in English are welcome: open an issue.

## Quick start

You need GTA VI, [VISE](https://github.com/letilav0/VISE) already installed, and Python 3.11 or newer.

```sh
git clone https://github.com/mrfrenchbox/teknivice.git
cd teknivice
pip install -r requirements.txt
python teuf.py            # asks where the game and VISE are, builds the walls, installs
```

No command line? Download the project as a ZIP, unpack it, then double-click `installer.bat` on Windows or run `installer.sh` on Linux. The installer asks its questions in French for now.

The mod itself speaks English, Italian, Spanish, German, Dutch, Portuguese, Polish and Czech: **Delete**, « Réglages », then « Langue » until yours comes up. All but English are AI translations nobody has proofread yet: corrections are welcome.

Restart the game, find flat ground, press **F5**. **End** packs up, **Delete** opens the menu, **Home** takes you to a party.

**On a controller, LB + D-pad right** (L1 + D-pad right) opens the same menu, and everything is in there. The controller rumbles when something needs you, and counts you in at the lighting desk.

Developed on Linux. The commands are meant to work on Windows too, but nobody has tried yet.

> **Flashing lights warning.** To turn them off: **Delete**, "Settings", "Flashing lights: off". Nothing blinks any more, and the choice is saved.

## What is not in here

No music, no GTA VI files, no way to get the game, nothing for online play. The 3D models are built on your machine from your own copy of the game: do not share the built files.

Free fan project, not affiliated with Rockstar Games, Take-Two Interactive, or the speaker brands. Code under [GPL-3.0](LICENSE); see [docs/licences.md](docs/licences.md).
