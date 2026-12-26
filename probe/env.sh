IMAGE=$SMALLTALK_CI_IMAGE
VM=$SMALLTALK_CI_VM
file "$VM" || true
[ -d "$VM" ] && VM=$VM/pharo
