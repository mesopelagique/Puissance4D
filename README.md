# Puissance4D

**Connect Four for 4D.** Two players, seven columns, four in a row. Built on [Hero](https://github.com/mesopelagique/Hero) (`cs.hero`).

<p align="center"><img src="Project/Sources/Forms/Game/form.png" width="480" alt="The Puissance4D board" /></p>

## Play

Open the project — `On Startup` opens the board. Click a **▼** above a column to drop your disc; red and yellow alternate. Line up four in any direction to win. **New game** clears the board.

## The drop is the whole point

A move is a disc falling straight down a column into the lowest free cell. The instant you pick a column the target cell is known, so there is no physics to simulate — the drop is **one tween**, and `easeOutBounce` gives it the bounce on landing for free:

```4d
This.transition.animate($disc)\
	.to({left: This.holeLeft[$col][$row]; top: This.holeTop[$col][$row]})\
	.duration(220+($row*80))\
	.easing("easeOutBounce")\
	.then(Formula(Form.game._onLanded()))\
	.start()
```

`.to({left; top})` without a size is a **move** — the disc keeps its diameter and travels — and the duration grows with the distance fallen, so a disc into an empty column takes longer than one landing on a full stack. When it lands, `.then()` commits the cell and checks for a win.

No mouse-coordinate maths, either: the seven **▼** are real buttons with plain `onClick`, so a click never has to be converted from window to form space.

## Turn-based, so the timer looks after itself

Unlike the arcade games in this family, nothing here polls or re-arms the timer. The engine runs its own timer while a disc is falling (or the winning line is pulsing) and releases it when everything is still:

```4d
: (Form event code=On Timer)
	Form.transition.onTimer()   // that is all
```

## Layout lives in the form

The 42 `hole_<col>_<row>` sockets are read on load (like Taquin's slots), so each disc's target is a socket's own position. Move the sockets in the form editor and the game follows. A pool of 42 hidden discs is coloured and flown in as they are played.

## Win detection is verified

The four-in-a-row check scans the four axes (horizontal, vertical, both diagonals) outward from the just-placed disc — a win can only be made by the last disc, so that is enough. The logic was ported out and run against a brute-force full-board scan over **30 000 random games**: zero disagreements, zero malformed winning lines. The winning four then pulse (a scale loop chained through `.then()`) until the next game.

## `cs.ConnectFour`

|Properties|Description|Type|
|:----------|:-----------|:-----------|
|**.grid**| `[col][row]` → 0 empty, 1 red, 2 yellow (row 0 = top) | `Collection` |
|**.player**| Whose turn: 1 or 2 | `Integer` |
|**.moves** / **.over**| Game state | `Integer` / `Boolean` |

| Functions | Action |
|:-------- |:------ |
|.**play** (*col*) | Drop into column 0–6. Ignored while a disc is falling or the game is over |
|.**reset** () | Clears the board and starts a new game |
