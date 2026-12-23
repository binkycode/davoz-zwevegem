# Davoz Zwevegem — uitslagen

Static website with the results, fixtures and rankings of all Davoz Zwevegem teams
(stamnummer W-0830), based on the public VolleyAdmin2 XML feed of Volley Vlaanderen.

## How it works

- `scripts/fetch-data.mjs` downloads the club's matches
  (`wedstrijden_xml.php?province_id=9&stamnummer=W-0830`) and the ranking of each series
  (`rangschikking_xml.php?province_id=9&reeks=<code>`), and writes `site/data.json`.
- `site/` is a plain HTML/CSS/JS site (no build step) that renders `data.json`.
- The GitHub Action in `.github/workflows/publish.yml` refreshes the data every hour and
  publishes `site/` to GitHub Pages. If the feed is down, the run fails and the previous
  version stays online.

The feed has no CORS headers, so browsers cannot call it directly — that is why the data is
fetched at build time.

## Run locally

```bash
node scripts/fetch-data.mjs
python -m http.server 8765 --directory site
```

Then open http://localhost:8765.

## Publish on GitHub Pages

1. Create a repository on GitHub and push this folder to the `main` branch.
2. In the repository: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. The workflow runs on every push and every hour; trigger it manually via **Actions → Publish site → Run workflow**.

## Refresh on time from the Raspberry Pi

GitHub often runs scheduled workflows hours late, even on match days. `deploy/` holds a systemd
timer that starts the workflow from the Pi: every hour, and every 15 minutes on Saturday and Sunday
between 10:00 and 23:00. GitHub's own schedule stays as a fallback.

1. Create a fine-grained GitHub token for this repository only, with **Actions: Read and write**.
2. On the Pi, put `DAVOZ_GITHUB_TOKEN=<token>` in `~/.config/davoz-refresh.env` (`chmod 600`).
3. Copy `davoz-refresh.sh` to `~/davoz-refresh/`, and the `.service` and `.timer` files to
   `/etc/systemd/system/`.
4. Run `sudo systemctl daemon-reload && sudo systemctl enable --now davoz-refresh.timer`.

## Installable app and offline use

The site is a Progressive Web App: `site/manifest.webmanifest` plus the icons in
`site/icons/` let phones add it to the home screen (Android/Chrome shows an "Installeer app"
button; on iPhone use Share → Add to Home Screen). `site/sw.js` caches the pages and the last
loaded `data.json`, so the results stay visible offline. It fetches from the network first,
so online visitors always get fresh data. Bump `CACHE` in `sw.js` when the list of cached
files changes.

iOS never offers installation by itself, so once somebody has a favourite team the weekend page
and Mijn ploeg show an install card in the browser: on iPhone/iPad the Share → "Zet op
beginscherm" steps, on Android a button that opens Chrome's install prompt. "Niet nu" hides it for
30 days, "Niet meer tonen" for good (`localStorage` key `davoz-installatie-tip`). `#/installeren`
is a page with the steps for both platforms, meant for the "Meer uitleg" link and a QR code.

The volleyball mark is defined once in `scripts/ball.mjs` (three panels turning around the
centre, built from circular arcs). `node scripts/ball.mjs` prints the SVG path used for the
favicon and the header in `site/index.html`; `node scripts/make-icons.mjs` draws the PNG icons
from the same geometry (no dependencies). Rerun both only when the artwork changes and commit
the results.

## Analytics

Anonymous visitor statistics via [GoatCounter](https://davoz-zwevegem.goatcounter.com)
(no cookies, no personal data). Automatic counting is off (`no_onload`); `app.js` counts each
`#/…` view as its own page (`/`, `/weetjes`, `/ploegen`, `/installeren`, `/mijn-ploeg/<team>`,
`/ploeg/<team>`, `/ploeg/<team>/match/<nr>`), records `favoriet-aan` / `favoriet-uit` events when a
star is tapped, `tab-uitslagen/<team>`, `tab-kalender/<team>` and `tab-klassement/<team>` events when a
tab on a team page is tapped (not for the tab the page opens on), and records events for clicks with a `data-track` attribute (calendar buttons,
Maps routes), for "Installeer app", installations and launches from the home screen.

Install funnel: `installatie-tip-getoond` (once per page load), `installatie-tip-later` /
`installatie-tip-nooit`, `app-installeer-klik` and `app-geinstalleerd` (Android only), and
`app-eerste-start`, sent once per installation on its first launch from the home screen. That
last one is the closest thing to an install count on iPhone, where Safari reports nothing.
`app-geopend` counts every launch. GoatCounter ignores localhost, so local testing is not counted.

## Navigation and favourite teams

A tab bar at the bottom holds four sections: **Weekend** (`#/`), **Mijn ploeg** (`#/mijn`),
**Ploegen** (`#/ploegen`, all teams grouped by `group` in `config.json`: Seniors, Jeugd, and the
cup series under Beker) and **Weetjes** (`#/weetjes`). A star on every team marks it as a
favourite. Favourites are stored in `localStorage` (`davoz-favorieten`, a list of team keys), so
only on that device and without cookies; when storage is blocked the site works without them.
Favourites appear at the top of the weekend page and on Mijn ploeg (with a switcher when there are
several). The installed app opens on Mijn ploeg when a favourite is set; the website keeps the
weekend as its start page. Team keys contain the VolleyAdmin team id, so favourites may need to be
set again when a new season brings new ids.

Text sizes are in `rem` and running text uses the system font, so on iPhone the site follows the
text size set in iOS.

## Calendar subscriptions

Every build also writes iCalendar feeds to `site/agenda/`: one per team
(`agenda/<series>-<team id>.ics`) and one for the whole club (`agenda/davoz-zwevegem.ics`).
Team pages and the weekend page offer subscribe links (webcal for Apple/Outlook, Google
Calendar, or copy the URL). Events keep a stable UID, so moved matches update in place;
upcoming matches carry a reminder one hour before the start. `siteUrl` in `config.json`
is used for the links back to the site inside each event.

## Sports hall addresses

The feed only names halls as "Town, Hall". `halls.json` holds the street address and
coordinates per hall; the build adds them to each match together with a Google Maps link.
A hall that is missing from `halls.json` still gets a Maps link based on its name.

`halls.json` is filled once from the hall pages on volleyscores.be. When new halls appear
(e.g. at the start of a season), run this locally and commit the updated `halls.json`:

```bash
node scripts/fetch-data.mjs && node scripts/fetch-halls.mjs
```

The script only looks up halls that are not in the file yet; fix an address by editing the file.

## Configuration

`bickyBelow` in `config.json` sets the Bicky threshold for all teams: a set won while the
opponent stays below this many points earns a burger icon and counts on the "Weetjes" page
(season facts, computed in the browser from `data.json`). A team entry may override it.

`config.json` holds the club (name, stamnummer, province) and a friendly label per series
code (`WP3DA` → "Dames A · Promo 3 Dames"). New series that are not listed still appear,
labelled with their code — add them to `config.json` to give them a nice name and position.
