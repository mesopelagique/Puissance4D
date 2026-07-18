/*
ConnectFour — Puissance 4, dropped by the Hero component (cs.hero).

Why this game suits the engine: a move is a disc falling straight down a column
into the lowest free cell — a single tween, and easeOutBounce gives the landing
its bounce for free. No physics loop, no collision: the target cell is known the
instant the column is chosen, so the whole drop is one .to() with a bounce.

Input is the seven ▼ buttons, one per column — plain onClick, no MOUSE POSITION
and no window-to-form coordinate conversion to get subtly wrong.

The board layout is read from the form: 42 hole_<col>_<row> sockets give the disc
targets, so moving them in the form editor moves the game. A pool of 42 hidden
discs is coloured and flown in as they are played. Store the instance in Form.game.

Internals are 0-based: col 0..6, row 0..5 with row 0 at the TOP; the form names
are col+1 / row+1. Cells hold 0 (empty), 1 (red), 2 (yellow).
*/

property transition : cs.hero.ElementTransition
property cols : Integer:=7
property rows : Integer:=6

property holeLeft : Collection   // [col][row] -> disc target left
property holeTop : Collection    // [col][row] -> disc target top
property grid : Collection       // [col][row] -> 0 | 1 | 2
property discAt : Collection     // [col][row] -> disc object name

property player : Integer        // 1 red, 2 yellow
property poolIndex : Integer     // next free disc in the pool (1..42)
property moves : Integer
property busy : Boolean           // a disc is in flight; ignore clicks
property over : Boolean
property pulsing : Boolean        // the winning line is looping
property discSize : Real          // socket / disc side, read from the form
property logoW : Real             // the 4D logo overlay, read from the form
property logoH : Real

property _pendingCol : Integer
property _pendingRow : Integer

Class constructor($transition : cs.hero.ElementTransition)

	This.transition:=$transition

	// Read the socket geometry once — the form is the source of truth
	This.holeLeft:=[]
	This.holeTop:=[]

	var $c; $r : Integer

	For ($c; 0; This.cols-1)

		This.holeLeft.push([])
		This.holeTop.push([])

		For ($r; 0; This.rows-1)

			var $hole:=cs.hero.ElementState.new("hole_"+String($c+1)+"_"+String($r+1))
			This.holeLeft[$c].push($hole.left)
			This.holeTop[$c].push($hole.top)

		End for

	End for

	This.discSize:=cs.hero.ElementState.new("hole_1_1").width

	var $logo:=cs.hero.ElementState.new("logo_1")
	This.logoW:=$logo.width
	This.logoH:=$logo.height

	This.reset()

	// MARK:- [Game flow]
	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
Function reset()

	This.transition.stop()
	This.pulsing:=False

	This.grid:=[]
	This.discAt:=[]

	var $c; $r : Integer

	For ($c; 0; This.cols-1)

		This.grid.push([])
		This.discAt.push([])

		For ($r; 0; This.rows-1)

			This.grid[$c].push(0)
			This.discAt[$c].push("")

		End for

	End for

	// Park every disc and its logo hidden
	var $i : Integer

	For ($i; 1; This.cols*This.rows)

		OBJECT SET VISIBLE(*; "disc_"+String($i); False)
		OBJECT SET VISIBLE(*; "logo_"+String($i); False)

	End for

	This.player:=1
	This.poolIndex:=1
	This.moves:=0
	This.busy:=False
	This.over:=False

	OBJECT SET VISIBLE(*; "message"; False)
	This._setTurn()

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// Called from a ▼ button: drop into column $col (0-based)
Function play($col : Integer)

	If (This.over) || (This.busy)

		return

	End if

	var $row : Integer:=This._lowestEmpty($col)

	If ($row<0)  // column full

		return

	End if

	This.busy:=True

	// Take a disc, colour it for the player, place it at the top of the column…
	var $disc : Text:="disc_"+String(This.poolIndex)
	var $logo : Text:="logo_"+String(This.poolIndex)
	This.poolIndex:=This.poolIndex+1
	This._colorFor($disc; This.player)

	// Spawn disc and logo at the top of the column. Spawn at the socket size, not
	// the disc's current width: a disc reused from a previous game may have been
	// left enlarged by the winning pulse.
	This._placeDisc($disc; This.holeLeft[$col][0]; This.holeTop[$col][0])
	OBJECT SET VISIBLE(*; $disc; True)
	OBJECT SET VISIBLE(*; $logo; True)

	This.discAt[$col][$row]:=$disc
	This._pendingCol:=$col
	This._pendingRow:=$row

	var $duration : Real:=220+($row*80)

	// Let it fall — easeOutBounce is the bounce on landing, in one tween. The logo
	// rides the exact same curve, so it stays glued to the disc.
	This.transition.animate($disc)\
		.to({left: This.holeLeft[$col][$row]; top: This.holeTop[$col][$row]})\
		.duration($duration)\
		.easing("easeOutBounce")\
		.then(Formula(Form.game._onLanded()))\
		.start()

	This.transition.animate($logo)\
		.to(This._logoBox(This.holeLeft[$col][$row]; This.holeTop[$col][$row]; This.discSize))\
		.duration($duration)\
		.easing("easeOutBounce")\
		.start()

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// The disc has landed: commit it, then decide the game
Function _onLanded()

	var $col : Integer:=This._pendingCol
	var $row : Integer:=This._pendingRow

	This.grid[$col][$row]:=This.player
	This.moves:=This.moves+1

	var $line : Collection:=This._winningLine($col; $row)

	Case of

			//______________________________________________________
		: ($line.length>0)

			This.over:=True
			This._highlight($line)
			This._say((This.player=1) ? "Red wins!" : "Yellow wins!")

			//______________________________________________________
		: (This.moves>=(This.cols*This.rows))

			This.over:=True
			This._say("Draw.")

			//______________________________________________________
		Else

			This.player:=(This.player=1) ? 2 : 1
			This._setTurn()

			//______________________________________________________
	End case

	This.busy:=False

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// Place a disc and its logo instantly at a socket (top-left), at socket size
Function _placeDisc($disc : Text; $left : Real; $top : Real)

	OBJECT SET COORDINATES(*; $disc; $left; $top; $left+This.discSize; $top+This.discSize)

	var $logo : Text:="logo_"+Substring($disc; 6)  // disc_N -> logo_N
	var $box : Object:=This._logoBox($left; $top; This.discSize)
	OBJECT SET COORDINATES(*; $logo; $box.left; $box.top; $box.left+$box.width; $box.top+$box.height)

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// The logo box centred in a disc box of side $size (keeps the SVG aspect at any scale)
Function _logoBox($discLeft : Real; $discTop : Real; $size : Real) : Object

	var $scale : Real:=$size/This.discSize
	var $w : Real:=This.logoW*$scale
	var $h : Real:=This.logoH*$scale

	return {\
		left: $discLeft+(($size-$w)/2); \
		top: $discTop+(($size-$h)/2); \
		width: $w; \
		height: $h\
		}

	// MARK:- [Board logic]
	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// Lowest empty row in a column (highest index = bottom), or -1 if full
Function _lowestEmpty($col : Integer) : Integer

	var $r : Integer

	For ($r; This.rows-1; 0; -1)

		If (This.grid[$col][$r]=0)

			return $r

		End if

	End for

	return -1

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// Four-in-a-row through the just-placed cell, in any of the four axes.
	// Returns the winning cells ([[col;row];…]) or an empty collection.
Function _winningLine($col : Integer; $row : Integer) : Collection

	var $axes : Collection:=[[1; 0]; [0; 1]; [1; 1]; [1; -1]]
	var $axis : Collection

	For each ($axis; $axes)

		var $line : Collection:=This._collectLine($col; $row; $axis[0]; $axis[1])

		If ($line.length>=4)

			return $line

		End if

	End for each

	return []

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// All consecutive same-player cells through ($col;$row) along ±($dc;$dr)
Function _collectLine($col : Integer; $row : Integer; $dc : Integer; $dr : Integer) : Collection

	var $me : Integer:=This.grid[$col][$row]
	var $cells : Collection:=[[$col; $row]]

	var $step : Integer
	var $c; $r : Integer

	// forward, then backward
	For ($step; 0; 1)

		var $sc : Integer:=($step=0) ? $dc : -$dc
		var $sr : Integer:=($step=0) ? $dr : -$dr

		$c:=$col+$sc
		$r:=$row+$sr

		While ($c>=0) && ($c<This.cols) && ($r>=0) && ($r<This.rows) && (This.grid[$c][$r]=$me)

			$cells.push([$c; $r])
			$c:=$c+$sc
			$r:=$r+$sr

		End while

	End for

	return $cells

	// MARK:- [Winning flourish]
	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
Function _highlight($cells : Collection)

	This.pulsing:=True

	var $cell : Collection

	For each ($cell; $cells)

		This._pulse(This.discAt[$cell[0]][$cell[1]])

	End for each

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// A scale loop chained through .then() until reset flips pulsing off. The
	// direction is read from the current size rather than passed as a parameter —
	// the engine controls the .then() call's arguments, so there is nowhere to
	// thread an "up/down" flag through.
Function _pulse($name : Text)

	If (Not(This.pulsing))

		return

	End if

	var $grown : Boolean:=cs.hero.ElementState.new($name).width>(This.discSize*1.08)
	var $factor : Real:=$grown ? 1 : 1.16

	This.transition.animate($name)\
		.to(This._scaled($name; $factor))\
		.duration(360)\
		.easing("easeInOutCubic")\
		.then(Formula(Form.game._pulse($1.target)))\
		.start()

	// The logo swells with its disc — same centre, same factor, same timing
	var $logo : Text:="logo_"+Substring($name; 6)
	var $home : cs.hero.ElementState:=cs.hero.ElementState.new($name)
	var $side : Real:=This.discSize*$factor

	This.transition.animate($logo)\
		.to(This._logoBox(($home.left+$home.right)/2-($side/2); ($home.top+$home.bottom)/2-($side/2); $side))\
		.duration(360)\
		.easing("easeInOutCubic")\
		.start()

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
	// Scale about the centre. Sized from the socket, never from the current size,
	// so the loop cannot drift ever bigger.
Function _scaled($name : Text; $factor : Real) : Object

	var $home : cs.hero.ElementState:=cs.hero.ElementState.new($name)
	var $cx : Real:=($home.left+$home.right)/2
	var $cy : Real:=($home.top+$home.bottom)/2
	var $s : Real:=This.discSize*$factor

	return {left: $cx-($s/2); top: $cy-($s/2); width: $s; height: $s}

	// MARK:- [Display]
	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
Function _colorFor($name : Text; $player : Integer)

	If ($player=1)

		OBJECT SET RGB COLORS(*; $name; 0x00A02328; 0x00E5484D)  // red: stroke, fill

	Else

		OBJECT SET RGB COLORS(*; $name; 0x00B8860B; 0x00FFC53D)  // yellow

	End if

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
Function _setTurn()

	If (This.player=1)

		OBJECT SET RGB COLORS(*; "turnDisc"; 0x00A02328; 0x00E5484D)
		OBJECT SET TITLE(*; "turnLabel"; "Red to play")

	Else

		OBJECT SET RGB COLORS(*; "turnDisc"; 0x00B8860B; 0x00FFC53D)
		OBJECT SET TITLE(*; "turnLabel"; "Yellow to play")

	End if

	// === === === === === === === === === === === === === === === === === === === === === === === === === ===
Function _say($message : Text)

	OBJECT SET TITLE(*; "turnLabel"; $message)
	OBJECT SET TITLE(*; "message"; $message)
	OBJECT SET VISIBLE(*; "message"; True)
