# A synthetic adapter: marker file, mode, project folder.
# It says what it was given and then runs until it is stopped. It renders nothing.
marker=$1 mode=$2 project=$3
echo started >>"$marker"
case $mode in
  polite) sleep 600 & ;;
  stubborn) trap '' TERM; sleep 600 & ;; # a child inherits an ignored signal
  orphan) sleep 600 & child=$! ;;
  scratch) ln -s "$project" link; echo generated >file ;;
esac
echo "project=$project"
echo "cwd=$(pwd -P)"
echo "child=$!"
env | sed 's/^/env:/'
echo ready
[ "$mode" = orphan ] && exit 0
while :; do sleep 1; done
