# Absorb + Shelfmark

Adds a "Find a book" screen to [Absorb](https://github.com/pounat/absorb)
(Settings → Find a book). It searches your self-hosted Shelfmark through your
Audiobookshelf server and lets allowed users request a download.

Nothing from Absorb is copied here. A GitHub Action fetches the latest upstream
release every 6 hours, overlays `overlay/`, applies the small edits in
`scripts/apply.sh`, builds the `dev` flavor APK (installs beside stock Absorb
as "Absorb+") and publishes it as a release in this repo. Track this repo's
releases in Obtainium for updates.

## One-time setup

1. Create a keystore and keep it safe (losing it means uninstalling to update):
   keytool -genkeypair -v -keystore absorb-shelfmark.jks -alias absorb -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 absorb-shelfmark.jks
2. Add repo secrets: KEYSTORE_B64 (the base64), KEYSTORE_PASSWORD, KEY_ALIAS (absorb).
   Never commit the .jks file.
3. Actions tab → "Build Absorb + Shelfmark" → Run workflow.

## Server side (Audiobookshelf container)

The app calls /api/shelfmark/* on your ABS server (the router you installed in
ABS). To restrict who can request downloads, run server/patch-allowlist.js in
the container, then list usernames in /config/shelfmark-users.json, e.g.
["Shane","Alex"]. Edits made inside the container are lost if it is recreated,
so keep copies of ShelfmarkRouter.js, ApiRouter.js and the patch script.

## If a build fails

scripts/apply.sh exits with an "anchor not found" error when upstream moved a
line it edits (api_service.dart part list, the admin_screen import, or the
"All Bookmarks" row in settings_screen.dart). Update the anchor and re-run.

Absorb is GPL-3.0; this repo only contains new files and a small edit script.
