<img src="banner.png" width="500" height="500">





# Claude Tag
An unofficial Claude made Gorilla Tag clone

<img src="gameicon.png" width="300" height="300">

## Requirements:
* Quest Headset
* Developer mode

## How to Install
1. Download latest build
2. Open the Meta Files App
3. Click on the 3 dots on the file (Should be called "ClaudeTag.apk")
4. Click open with
5. Select Package installer
6. Agree to using files to install apps
8. Hit Install
9. When done Hit open
### Have fun!

## Update Log
Build 39
Unknown???

## Disclaimer
I don't own gorilla tag or their movement, this was made from scratch by Claude itself!

## Meta Horizon Store submission (what you need to do yourself)

I can't upload for you: it needs your own Meta developer account. Ready-made art is in `store/`:
icon `icon-512.png` / `icon-1024.png`, covers `cover-landscape-2560x1440.png`, `cover-2160x1200.png`, `cover-square-1008.png`.

1. Create an organisation at developers.meta.com and register the app (Quest).
2. Build a **release** APK signed with your own keystore (the CI one is a debug-style build) and upload it with the Meta Quest Developer Hub or `ovr-platform-util`.
3. Meta requires an entitlement check, a privacy policy, age rating and a store listing, and the app goes through review.
4. Heads up: Claude Tag copies Gorilla Tag's look and ideas, so the review may reject it. Use your own names, art and map designs, and keep "unofficial fan game" off the store listing's branding claims.

## Developers
Put your 6-character player code (shown on the stump PC, ROOM page) on its own line in `developers.txt`. You then get the mod menu, the ADMIN cosmetic and the DEV icon on the cosmetic stand. For the online server, set the same codes in Render as `DEV_CODES` (comma separated).

## TV clips
The dev-room TV remote plays local `.ogv` (Theora) clips. YouTube cannot play inside the game. Convert a video with
`ffmpeg -i in.mp4 -c:v libtheora -q:v 5 -c:a libvorbis tv/clip.ogv`, list it in `tv/index.txt`, or drop it in `Movies/ClaudeTag` on the headset.

## TV: YouTube videos (like VRChat)
Developers in the dev room can paste a YouTube link. The **server** downloads the video with `yt-dlp`, converts it with `ffmpeg`
(480p, max 15 minutes) and every player in the lobby watches it in sync; PLAY / PAUSE / SPEED / skip are shared too.
This needs the Docker version of the server (`render.yaml` + `server/Dockerfile`). On Render: create the service again from the
Blueprint (or switch its runtime to Docker with Dockerfile `./server/Dockerfile` and context `.`), keep `MOD_KEY`.
YouTube sometimes blocks servers ("confirm you're not a bot"). Fix: export your YouTube cookies as `cookies.txt` and paste its text in the `YT_COOKIES` env var.
