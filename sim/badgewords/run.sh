#!/bin/bash
. sim/rig.sh; exec 2>&1
bash sim/apps/install.sh || exit 1
sleep 5
R='abel|adge|ccessory|^icon$|^setIcon|location'
for c in SBIconView SBIconBadgeView SBIcon SBApplicationIcon SBFolderIcon SBIconLabelImageParametersBuilder SBIconLabelImageParameters SBIconSimpleLabelView SBIconLegibilityLabelView SBUILegibilityView SBHIconManager SBHIconLayerView SBIconImageView; do echo "=== $c"; js "rigMethods('$c','$R')"; done > $RIG/methods.txt
echo "=== colour" >> $RIG/methods.txt; for c in UIImage UIColor CIContext SBHIconImageCache SBHIconLayerView ISIcon IFImage; do js "rigMethods('$c','verage|ominant|egionColor|pixel|toBitmap|imageForIcon|cacheImage|imageWithInfo|olorAt')"; done >> $RIG/methods.txt
for c in SBIconLabelImageParametersBuilder SBIcon SBIconImageView; do echo "=== all $c"; js "rigMethods('$c','')"; done >> $RIG/methods.txt
js "const V=views('SBIconView'); V.length+' icon views: '+V.map(v=>v.location()+' '+v.icon()).join('\n')"
js "const im=cls('SBIconController').sharedInstance().iconManager().iconModel(); const a=im.leafIconForIdentifier_('com.apple.mobilecal')||views('SBIconView')[0].icon(); a.setOverrideBadgeNumberOrString_(3); 'badge '+a.badgeValue()+' '+a.badgeNumberOrString()"
sleep 2; shot 01-badge
js "const v=views('SBIconView').find(v=>v.icon().badgeValue()>0); v?rigTree(v)+'\n'+v.currentAccessoryType()+' '+v.labelView()+' '+v.labelView().imageParameters():'no badge view'"
js "const v=views('SBIconView')[0]; v._labelImageParameters()+''"
exit 0
