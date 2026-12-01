set found {}
for {set i 0} {$i < [gtkwave::getNumFacs]} {incr i} {
  set f [gtkwave::getFacName $i]
  if {[regexp {^version_check_tb\.(clk|por_n|check|version|accept|replay|dut\.last_version)(\[[0-9:]+\])?$} $f]} {lappend found $f}
}
gtkwave::addSignalsFromList $found
gtkwave::/Time/Zoom/Zoom_Full
