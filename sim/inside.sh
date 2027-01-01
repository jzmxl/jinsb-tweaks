#!/bin/bash
# The same Home Screen without a finger (Xcode's finger tests do not work with iOS 27 on GitHub's Macs): icons are
# moved through SpringBoard's own model, in edit mode too, and the ends of swipes are played back.
. sim/rig.sh; bad=0
P="const C=cls('SBIconController').sharedInstance(), M=C.iconManager(), I=M.iconModel(), R=I.rootFolder(), D=views('SBDockView')[0], L=D.dockListView(), S=L.superview(), K=L.model();
 const pitch=()=>L.centerForIconAtIndex_(1)[0]-L.centerForIconAtIndex_(0)[0], x0=()=>L.convertPoint_toView_(L.centerForIconAtIndex_(0),null)[0], put=n=>{const i=I.leafIconForIdentifier_('com.rig.app'+String(n).padStart(2,'0')); for(const l of R.lists()) if(l.directlyContainsIcon_(i)) l.removeIcon_(i); K.addIcon_(i);},
 swipe=x=>{S.setContentOffset_([x,0]); S._scrollViewDidEndDecelerating();}, on=()=>K.icons().filter(i=>{const v=L.iconViewForIcon_(i); if(!v) return false; const f=v.convertRect_toView_(v.bounds(),null); return f[0]>16 && f[0]+f[2]<424;}).length,
 look=()=>'icons '+K.numberOfIcons()+' columns '+L.layout().layoutConfiguration().numberOfPortraitColumns()+' frame '+L.frame().map(Math.round)+' offset '+Math.round(S.contentOffset()[0])+' pitch '+pitch().toFixed(1)+' first '+x0().toFixed(1)+' visible '+on()+' room '+L.maximumIconCount()+' full '+L.isFull()+' spacing '+L.iconSpacing()+' editing '+L.isEditing(); "
ask() { js "$P $1"; }
want() { r=$(ask "$2"); if [ "$r" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1   [$r, wanted $3]"; bad=1; fi; }
X="K.icons().map((_,i)=>L.convertPoint_toView_(L.centerForIconAtIndex_(i),null)[0].toFixed(2)).join(' ')"
two=$(ask "$X"); ask "[1,2].forEach(put)" >/dev/null; sleep 2; four=$(ask "$X"); echo "stock places: $two / $four"
js "rigStart()"; sleep 1; near() { python3 -c "import sys; a,b=[list(map(float,x.split())) for x in sys.argv[1:3]]; d=max(abs(p-q) for p,q in zip(a,b)) if len(a)==len(b) else 99; print('%.2f pt' % d); sys.exit(d>1)" "$1" "$2"; }
where() { r=$(ask "$X"); if d=$(near "$r" "$3"); then echo "ok    $1   [at most $d off]"; else echo "FAIL  $1   [$r, wanted $3]"; bad=1; fi; }
where "four icons stay where they were" "" "$four"
ask "K.icons().slice(2).forEach(i=>{K.removeIcon_(i); R.lists()[0].addIcon_(i);})" >/dev/null; sleep 2; want "two icons are where iOS has them" "$X" "$two"
ask "[1,2].forEach(put); look()"; sleep 1; where "four again" "" "$four"; shot i1-four; want "four icons: stock spacing" "pitch().toFixed(0)+' '+on()" "96 4"
ask "M.setEditing_(true); look()"; sleep 1
ask "put(3); look()"; sleep 2; ask "look()"; shot i2-five-editing; want "a fifth in edit mode: spacing" "pitch().toFixed(0)+' '+K.numberOfIcons()" "96 5"
ask "[4,5,6,7,8,9,10,11,12].forEach(put)"; sleep 2; ask "look()"; want "fourteen in edit mode" "pitch().toFixed(0)+' '+K.numberOfIcons()+' '+on()" "96 14 4"
ask "swipe(99999)"; sleep 1; shot i3-end-editing; want "the last ones can be reached" "S.setContentOffset_([S.contentSize()[0]-S.bounds()[2],0]); Math.round(S.contentOffset()[0]/pitch())+' '+on()" "10 4"
ask "K.removeIcon_(K.icons()[13]); 0"; sleep 2; ask "look()"; shot i4-removed-editing; want "one taken out at the end in edit mode" "pitch().toFixed(0)+' '+K.numberOfIcons()+' '+on()+' '+Math.round(S.contentOffset()[0]/pitch())" "96 13 4 9"
ask "D.setNeedsLayout(); D.layoutIfNeeded(); 0"; sleep 1; want "the dock lays itself out again in edit mode" "pitch().toFixed(0)+' '+on()" "96 4"
ask "M.setEditing_(false)"; sleep 2; ask "look()"; shot i5-done; want "after edit mode" "pitch().toFixed(0)+' '+on()" "96 4"
ask "swipe(2.4*96)"; sleep 1; want "a swipe stops on an icon" "(S.contentOffset()[0]/pitch()).toFixed(1)" "2.0"; shot i6-swiped
js "rigPref('scroll','Full pages')"; ask "swipe(3*96)"; sleep 1; want "full pages" "(S.contentOffset()[0]/pitch()).toFixed(1)" "4.0"; js "rigPref('scroll','Snap to icon')"
js "rigPref('shown',5)"; sleep 1; ask "look()"; want "five shown" "pitch().toFixed(1)+' '+on()" "81.0 5"; shot i7-five-shown
js "rigPref('shown',3)"; sleep 1; want "three shown" "pitch().toFixed(1)+' '+on()" "135.3 3"; js "rigPref('shown',4)"; sleep 1; want "four shown again" "pitch().toFixed(0)+' '+on()" "96 4"
js "rigSwitch(false)"; sleep 1; want "switched off: stock places" "D.viewWithTag_(741001)+' '+K.numberOfIcons()+' '+pitch().toFixed(0)" "null 13 96"; shot i8-off; js "rigSwitch(true)"; sleep 5; want "on again" "pitch().toFixed(0)+' '+on()" "96 4"
B=$(ask "K.icons().map(i=>i.uniqueIdentifier()).join(' ')"); sleep 5; sb_restart
ask "'after a respring without the tweak: '+K.numberOfIcons()"; shot i9-respring; js "rigStart()"; sleep 3
want "after a respring the dock is put back" "K.icons().map(i=>i.uniqueIdentifier()).join(' ')" "$B"; want "and looks right" "pitch().toFixed(0)+' '+on()" "96 4"; shot i10-put-back
xcrun simctl ui $UDID appearance dark; sleep 3; shot i11-dark; want "dark mode" "pitch().toFixed(0)+' '+on()" "96 4"
grep -E "ERROR|CRASH|does not exist|not supported|apart|dock:" $RIG/log.txt | head -20
exit $bad
