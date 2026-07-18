//%attributes = {"shared":true}
// Open Puissance4D. Click a ▼ to drop; four in a row wins.
#DECLARE

var $window : Integer
$window:=Open form window("Game"; Plain form window; Horizontally centered; Vertically centered)
DIALOG("Game")
CLOSE WINDOW($window)
