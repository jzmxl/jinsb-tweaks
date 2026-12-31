#!/bin/bash
# First look: does the stand-in load, and what is the dock of this iOS made of?
. sim/rig.sh
js 'device.model + " iOS " + device.system'
js 'views("SBDockView").length + " dock view(s), " + views("SBFloatingDockView").length + " floating"'
js 'rigTree(views("SBDockView")[0])'
js 'rigMethods("SBDockView", "")'
js 'rigMethods("SBDockIconListView", "dock|layout|column|row|model|spacing|scroll|icon.*size|vertical|allows|visible")'
js 'rigMethods("SBIconListGridLayoutConfiguration", "set|numberOf|insets")'
js 'rigMethods("SBIconListModel", "grid|max|number|add|insert|remove|allow|bounce")'
js 'const L=views("SBDockIconListView")[0]; [L.layout(), L.layout().layoutConfiguration().numberOfPortraitColumns(), L.layout().layoutConfiguration().portraitLayoutInsets(), L.model().gridSize(), L.model().maxNumberOfIcons(), L.model().numberOfIcons(), L.iconImageSize(), L.frame(), views("SBDockView")[0].dockListViewFrame()].map(String).join(" | ")'
shot 01-stock
js 'rigStart()'; sleep 1
js 'rigTree(views("SBDockView")[0])'
shot 02-tweak-on
