# The widgets project with a develop branch on the remote that main does
# not have; GitHub is out of reach.
. "$(dirname "$0")/../../issue-project.sh"

git switch -q -c develop
cat >lib/count.js <<'EOF2'
// Counts the widgets in a group.
module.exports = (group) => group.widgets.length;
EOF2
git add lib/count.js
git commit -q -m "feat: count the widgets in a group"
git push -q origin develop 2>/dev/null
git switch -q main
git branch -q -D develop

finish_fixture
