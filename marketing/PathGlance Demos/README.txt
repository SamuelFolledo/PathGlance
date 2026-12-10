PathGlance Demos
================

How this folder works (set Dec 8, 2026; subfolders Dec 9)
   review/   Demos waiting for your review, under their plain names.
   old/      Versions you gave feedback on, renamed <name>_v<N> (N counts from 0).
             When you ask for changes, the reviewed file moves here and the new one goes to review/.
   final/    Demos you have approved.
   Each of the three has the same two subfolders, by shape:
      9x16/  tall, full-phone videos: Instagram and Facebook Reels, Stories, YouTube Shorts, TikTok, and
             the website's Watch row. The loading screen recordings are here too (they are the phone's
             own screen, a little taller than 9:16).
      4x5/   Instagram and Facebook feed posts and carousels, which show at most 4:5.
   thumbnails/ inside a shape folder holds each video's cover at that shape, named as its video.
   Voice samples (reference)/   Every American English Kokoro voice, for picking a narrator. Not demos.


final/9x16/ (approved Dec 9, 2026)
   R5 - I built my own PATH app.mp4  46.4 s  v4  the maker's story, told as "I"
   R3 - Make it yours.mp4            21.4 s  v4  the satisfying-UI reel: the real Widget tab, presets and Save
   R1 - Don't unlock.mp4             31.6 s  v4  the hero reel: the train is already on your lock screen
   Loading screen - fresh install.mp4            a quick load: one trip straight off the screen
   Loading screen - slow load.mp4                a long load: the last car waits at the edge, then leaves
   thumbnails/   each reel's cover, 1080 x 1920, picked by the owner on Dec 9: R5 at 0:14 (the 8:38 lock
                 screen), R3 at 0:05 (the Countdown preset), R1 at 0:06 (the lit phone). The site's
                 540-wide copies are landing/videos/*.jpg.

final/4x5/   empty until the 4:5 versions are approved.

review/4x5/ (Dec 9)
   R5, R3, R1 (4x5).mp4   1080 x 1350, full-bleed: a 4:5 window cut from each 9:16 reel that follows the
                          scene, so the hook, subtitles, callouts and end card stay in. 9:16 originals unchanged.
   images/      twelve annotated stills, three versions (A, B, C) each of the lock screen, the Trains tab,
                a train's stops and the Widget tab, with yellow callouts and white-box headlines.
   thumbnails/  three covers for each video at 4:5: A the picked frame, B the frame with its title,
                C a title card.
review/9x16/thumbnails/   covers B and C for each video at 9:16 (A is in final/9x16/thumbnails/).
   The posting plan, the slide captions and nine whole-post captions are in instagram.md.

old/4x5/
   R5 and R3 (4x5)_v0   the first 4:5 copies: each whole reel centred over a blurred copy of itself.
                        Replaced by full-bleed versions at the owner's request (no bars).

   Where this folder lives: marketing/PathGlance Demos/ in the PathGlance repo (moved from ~/Downloads
   on Dec 9, 2026). The reel sources are in marketing/animatics/src/.

   The reels are drawn animatics (moving storyboards), 1080 x 1920 (9:16), 30 fps, not the final ads:
   the final edit still adds music and live footage.

   Text kinds:
       Subtitles  what the narrator says: white heavy text with a black outline, one short line at a time,
                  the word being said in a white box with black text (timed from the voice itself).
       Callouts   labels on the app: yellow pills with black text, a yellow line and a ring round the thing.
       Hook       the opening headline: black text on white boxes at the top (also the cover).

   What v4 changed (your feedback on v3):
   - All reels: the end card has the sharp app icon, "Free beta", samuelfolledo.com/apps/pathglance and
     "Developed by Samuel Folledo"; the "Unofficial. Not affiliated..." line is gone. App screens fill the
     whole width (no black bars, nothing spilling past an edge). v3's R1 and R5 endings and R5's last
     scenes were hidden behind an earlier screen by a bug; they are back.
   - No time mismatches: R1 and R5 were shot this morning. R1 is 8:29 -> 8:30 AM (the lock screen, the
     widgets with PATH's live times and the Trains tab all at those minutes); R5 is 8:38 AM throughout.
     R3 uses the app's 9:16 AM sample throughout.
   - The lock screen's Rectangle is Default with the Condensed font, so three trains fit on each line
     next to a filled issue sign on WTC.
   - R1: new hook, "Ever wonder when the next two or three trains are coming? Or if the train you usually
     take has any issues?", answered by a callout on the WTC issue sign. The live ring is wider, with the
     green dot inside it (this morning the Trains tab had one live train at 8:30, so the ring is round it).
   - R3: the real Widget tab: the preset strip swipes Default -> Packed -> Countdown -> Departure board
     edited to one line over two rows (six trains); Round: Default -> Two lines; Inline: Two lines ->
     Three trains; Save is tapped on "Save", then the lock screen shows the new look.
   - R5: the widgets show the next three trains to 33rd and to WTC, with the issue sign on WTC, and the
     inline line reads "Wed 9 33rd 8:41 -> 9:04, 8:45, 8:49" (arrival at 33rd on the first). New line:
     "I can also see right away if there's a delay or an issue on my train, from my lock screen."
     Every callout points at its thing: "Nearest station" at "From J Sq", "Saved on the phone" on the
     app's Trains tab, "No signal" at "No Service" in its status bar, the issue and the muted count on the
     Issues tab. The "No account / No ads / Nothing tracked / Free" scene and the end question are back.
     The old-way answer shows the same two trains (8:41 -> 9:04, 8:45 -> 9:08).

   Voice: Kokoro af_heart (the same voice as "Voice samples (reference)/01 af_heart"), in every version
   since v1. Free, including for ads (Apache-2.0). The design page's in-page players speak with your
   browser's own voice instead, as a quick preview only.


old/9x16/
   R1, R3, R5 _v0   the first drafts, read by macOS Samantha (Apple's voices: personal use only, never ads)
   R1, R3, R5 _v1   af_heart, the first text and camera style (subtitles and callouts looked alike)
   R1, R3, R5 _v2   distinct text kinds with blue callouts and camera moves, drawn widgets
   R1, R3, R5 _v3   yellow callouts, real widget renders, late-evening times
   Loading screen - quick load / slow load / fresh install _v0
                    the loading screen before the larger text and the credit


Licences
   - Kokoro (Kokoro-82M by hexgrad, run with kokoro-onnx): Apache-2.0. Free to use, including in ads.
     It runs on this Mac; nothing is sent anywhere.
   - Apple's voices (Samantha, Siri and the other macOS voices): personal, non-commercial use only.
