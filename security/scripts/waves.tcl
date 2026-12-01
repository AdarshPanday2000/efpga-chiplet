set found {}
for {set i 0} {$i < [gtkwave::getNumFacs]} {incr i} {
  set f [gtkwave::getFacName $i]
  if {[regexp {loader\.(state|in_strobe|reject|done|cfg_strobe)(\[[0-9:]+\])?$} $f]} {lappend found $f}
}
puts "Adding: $found"
gtkwave::addSignalsFromList $found
gtkwave::/Time/Zoom/Zoom_Full
