# Deploying www.enricod.it

The site is static. A push to the VPS triggers a Hugo build; nginx serves
the result. Nothing runs at request time.

## One-time setup on the VPS

Install Hugo **extended** (WebP encoding is required):

```bash
hugo version   # must print "+extended"
```

Fedora/RHEL: `dnf install hugo`. Debian/Ubuntu: the distribution package is
often too old — take the `_extended_` `.deb` from
https://github.com/gohugoio/hugo/releases and pin the version.

From your laptop, get the deployment files onto the VPS:

```bash
# From your laptop — the VPS has no copy of the repo yet:
scp -r deploy <user>@<host>:/tmp/enricod-deploy
```

Create the bare repo and the working tree:

```bash
sudo mkdir -p /srv/git/enricod.git /var/www/enricod
sudo chown -R "$USER" /srv/git/enricod.git /var/www/enricod
git init --bare /srv/git/enricod.git
install -m 755 /tmp/enricod-deploy/post-receive /srv/git/enricod.git/hooks/post-receive
```

nginx: copy the `map` block from `/tmp/enricod-deploy/nginx.conf` into `http{}` (usually
`/etc/nginx/nginx.conf` or a file in `conf.d/`). The two `server` blocks in
`nginx.conf` (the port-80 redirect and the HTTPS site) **replace** the
existing site config for `www.enricod.it` / `enricod.it` — they are not
added alongside it. Delete the old PHP `root` directive and any
`fastcgi_pass`/`php-fpm` `location` blocks for this site before installing
the new config: leaving two `server` blocks with the same `server_name`
means nginx picks one and emits a `conflicting server name` warning, and
which one it picks is not something to rely on. Point `root` at
`/var/www/enricod/public`. Then:

```bash
sudo nginx -t && sudo systemctl reload nginx
```

Rollback: to redeploy an earlier commit, force-push it to the `main` ref
the post-receive hook builds from: `git push -f vps <previous-sha>:main`.

Once nginx is running, the uploaded copy is no longer needed:

```bash
rm -rf /tmp/enricod-deploy
```

## Deploying

From the laptop, once:

```bash
git remote add vps <user>@<host>:/srv/git/enricod.git
```

Then every deploy is:

```bash
git push vps main
```

## Verifying a deploy

```bash
for u in /index.php /galleries.php /about.php "/gallery.php?g=ethiopia"; do
  printf '%-28s ' "$u"
  curl -sI -o /dev/null -w '%{http_code} -> %{redirect_url}\n' "https://www.enricod.it$u"
done
```

All four must return `301` to the new paths.

## When the web admin arrives

The admin will write into `content/galleries/<name>/` on the VPS, commit,
and run `hugo`. At that point **the VPS working tree becomes the source of
truth for content** — pull it down with `git pull vps main` before editing
content locally.
