git fetch
git status

read -p "message (empty if stop) > " msg

if [ -z "$msg" ]; then
	echo "operation canceled"
	exit
fi

git add -A
git commit -a -m "$msg"
git push
