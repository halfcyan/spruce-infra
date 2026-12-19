# willowidk.dev

SvelteKit static site served by Nginx, plus a GitHub webhook that rebuilds it on push.
`willowidk-webhook.build` builds the webhook image (webhook, Node 24 and pnpm) from
`webhook/Containerfile`. Restart `willowidk-webhook-build` to rebuild it.

## Runtime layout

Both of these are ignored by Git:

- `site/` - a separate clone of the website repository. The webhook pulls and builds it here.
- `public/` - build output. Each build is copied to `public/releases/<commit>` and
  `public/current` is swapped to point at it, so Nginx never serves a half-written site.
  The two previous releases are kept for rollback.

```sh
git clone git@github.com:halfcyan/willowidk.dev.git site
```

pnpm's package store lives in the `willowidk-pnpm-store` volume so rebuilds don't
redownload everything.

## Setup

Create a `willowidk.dev` item in the `spruce` 1Password vault with a `WEBHOOK_SECRET`
field set to a fresh random secret, then render `.env`:

```sh
op inject -i .env.tpl -o .env
```

Start:

```sh
systemctl --user start willowidk-nginx willowidk-webhook
```

Nginx 404s until the first build exists, so run one by hand:

```sh
podman exec willowidk-webhook /opt/rebuild.sh
```

To roll back, point `current` at an older release:

```sh
ln -sfn releases/<commit> public/current
```

## GitHub webhook

URL:

```txt
https://webhook.willowidk.dev/hooks/rebuild-site
```

Settings:

- Content type: `application/json`
- Secret: same value as `.env`
- SSL verification: enabled
- Events: push events

## Nginx Proxy Manager

Website proxy host:

```txt
willowidk.dev -> http://willowidk-nginx:80
```

Webhook proxy host:

```txt
webhook.willowidk.dev -> http://willowidk-webhook:9000
```
