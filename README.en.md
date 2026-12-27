# Pose ta teuf

**Stack your wall, dial in the sound, bring the crowd.** An open source, single-player GTA VI mod about free parties and sound systems. "Pose ta teuf" is French for "set up your own free party".

[Version française](README.md) (the main documentation is in French; issues and pull requests in English are welcome)

![A free party in a clearing at night](docs/images/jeu_ouverture.jpg)

> **Inspired by [Pose ton son](https://posetonson.com)**, a free party game you can play for free in your browser, also in English. This mod would not exist without it: if you like the idea, go play it first. The two projects are separate, and no code, 3D model or image was taken from it.

> **Early days.** Free mode and the speaker walls run in game. Career mode is coded and tested outside the game, not played yet. Story mode is only a plan.

## What it does

- 15 speaker models at real or photo-measured size, stacked into 6 walls.
- A night that unfolds: soundcheck, opening, build-up, peak, sunrise. Lights, smoke, volume, crowd and clock follow.
- A DJ who mixes on the kick, and a front-of-house booth facing the wall.
- Moving heads, lasers, strobes and projection mapping synced to the kicks.
- Your own music, or the game's radio if you add none.
- Career mode: money, reputation, noise complaints, police, walls to buy.

## Quick start

You need GTA VI, [VISE](https://github.com/letilav0/VISE) already installed, and Python 3.11 or newer.

```sh
git clone https://github.com/mrfrenchbox/pose-ta-teuf.git
cd pose-ta-teuf
pip install -r requirements.txt
cp reglages.exemple.json reglages.json   # then write where the game and VISE are
python teuf.py verifier                  # shows what is missing
python teuf.py donneurs                  # once: reads what it needs from your own game
python teuf.py modeles                   # builds the walls, decor and lights
python teuf.py musique                   # optional: prepares your music
python teuf.py installer
```

Restart the game, find flat ground, press **F5**. **End** packs up, **Delete** opens the menu, **Home** takes you to a party.

Developed on Linux. The commands are meant to work on Windows too, but nobody has tried yet.

> **Flashing lights warning.** Set `STROBES = false` at the top of `mod/teuf.luau` to turn strobes off.

## What is not in here

No music, no GTA VI files, no way to get the game, nothing for online play. The 3D models are built on your machine from your own copy of the game: do not share the built files.

Free fan project, not affiliated with Rockstar Games, Take-Two Interactive, or the speaker brands. Code under [GPL-3.0](LICENSE); see [docs/licences.md](docs/licences.md).
