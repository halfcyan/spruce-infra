#!/bin/sh
set -eu

# pushes that land close together would otherwise build over each other
exec 9>/tmp/rebuild.lock
flock 9

releases=/srv/public/releases

cd /srv/site
git fetch origin main
git reset --hard origin/main

pnpm install --frozen-lockfile
pnpm build

rev=$(git rev-parse --short HEAD)
mkdir -p "$releases"
rm -rf "${releases:?}/$rev"
cp -a build "$releases/$rev"

# swap the symlink with a rename so nginx never sees a half-copied site
ln -sfn "releases/$rev" /srv/public/current.tmp
mv -T /srv/public/current.tmp /srv/public/current

cd "$releases"
ls -1t | grep -vx "$rev" | tail -n +3 | xargs -r rm -rf
