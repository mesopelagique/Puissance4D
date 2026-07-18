// Each disc is one falling tween (easeOutBounce), played by the cs.hero engine

Case of

		//______________________________________________________
	: (Form event code=On Load)

		Form.transition:=cs.hero.ElementTransition.new()
		Form.game:=cs.ConnectFour.new(Form.transition)

		// No SET TIMER(1) re-arm and no mouse polling: this is turn-based. The engine
		// runs its own timer while a disc falls (or the winning line pulses) and
		// releases it when idle. On Timer only has to drive it.

		//______________________________________________________
	: (Form event code=On Timer)

		Form.transition.onTimer()

		//______________________________________________________
	: (Form event code=On Clicked)

		var $name : Text:=FORM Event.objectName

		Case of

				//______________________________________________________
			: ($name="buttonReset")

				Form.game.reset()

				//______________________________________________________
			: (Position("drop_"; $name)=1)

				// drop_1 .. drop_7  ->  column 0 .. 6
				Form.game.play(Num(Substring($name; 6))-1)

				//______________________________________________________
		End case

		//______________________________________________________
	: (Form event code=On Unload)

		SET TIMER(0)

		//______________________________________________________
End case
