IMAGE=$(find "$HOME" "$RUNNER_TEMP" "$RUNNER_TOOL_CACHE" -name '*.image' -path '*mages*' 2>/dev/null | head -1)
[ -n "$IMAGE" ] || IMAGE=$(find / -name '*.image' 2>/dev/null | grep -i ci | head -1)
VM=$(find / -type f \( -name pharo -o -name Pharo \) -perm -u+x 2>/dev/null | grep -v '/bin/pharo$' | head -1)
[ -n "$VM" ] || VM=$(find / -type f -name pharo -perm -u+x 2>/dev/null | head -1)
echo "image $IMAGE vm $VM"
find / -name '*.image' 2>/dev/null | head; find / -type f -name 'pharo*' -perm -u+x 2>/dev/null | head
