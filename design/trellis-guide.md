# Making real 3D models of the soft toys (TRELLIS)

TRELLIS turns **one picture** into a 3D model (a `.glb` file). Sheepy and Waddle were made this way.
The better the picture, the better the model. So there are two steps:
**1. make a clean picture → 2. turn it into 3D.**

---

## Option A: free, no API key (start here)

1. **Take a photo** of the real toy:
   - plain background (a white sheet or wall)
   - daylight, no harsh shadows
   - toy standing or sitting upright, facing slightly to one side (a 3/4 view)
   - the whole toy in frame
2. **Clean it up in ChatGPT** (the normal ChatGPT app, free tier is fine). Attach the photo and paste the
   *clean-up prompt* below, plus that toy's line from the list.
3. **Make the 3D model:** open the TRELLIS.2 demo on Hugging Face (search "TRELLIS.2 Hugging Face space",
   the official one is by Microsoft). Upload the ChatGPT picture, press Generate, then download the `.glb`.
   If it says the GPU is busy, wait a few minutes and try again (it takes 1–3 minutes).
4. **Put it in the game:** save it as `game/models/<toyname>.glb` (e.g. `ellen.glb`) and tell Claude
   "I added ellen.glb". Claude slims it for phones and swaps it in.

## Option B: automatic, with an API key (paid)

This lets Claude make models for you without you uploading each one. It costs money per model
(roughly tens of cents each), so **a parent needs to set up the account and payment**.

- **3D:** [fal.ai](https://fal.ai/models/fal-ai/trellis-2) → sign up → Dashboard → **API Keys** → *Add key*.
  Add some credit in Billing.
- **Pictures (optional):** [OpenAI platform](https://platform.openai.com) → API keys → *Create new secret key*
  (separate from a ChatGPT subscription; also needs billing).
- Put the keys in a file called `.env` in the `soft-toy-war` folder, like this:

  ```
  FAL_KEY=paste-the-fal-key-here
  OPENAI_API_KEY=paste-the-openai-key-here
  ```

- **Never paste a key into the chat, a screenshot or GitHub.** `.env` is already ignored by git so it
  won't be uploaded. Then tell Claude "the keys are in .env".

---

## The clean-up prompt (paste into ChatGPT with your photo)

> Recreate this exact plush toy as a clean product photo for 3D scanning. Keep its real shape, proportions,
> colours, fabric and every detail (stitching, tags, embroidery) exactly as in my photo — do not redesign or
> "improve" it. Full body, standing upright, arms slightly away from the body, 3/4 front view, centred,
> soft even studio lighting, no shadows on the background, plain pure white background, nothing else in
> the picture, no text. Square image.

Then add the toy's own line:

| Toy | Add this line |
|---|---|
| Ellen | Soft rabbit plush with long floppy ears; keep the ears hanging down at the sides. |
| William | Tall teddy bear plush with big round paws; make the paws clearly visible. |
| Dragon | Dragon plush; wings spread a little so they don't touch the body, tail visible behind. |
| Sir Bruno Ruffles | Old dog plush, droopy ears, heavy and sturdy, sitting-up posture. |
| Vanilia | Very round, chubby rabbit plush; show the whole round belly. |
| Little Bright / Smanbow | Unicorn plush; horn and mane fully visible, legs apart a little. |
| Sophie | Corgi plush, standing on four legs, side-on 3/4 view so the legs are separate. |
| Boubou | Rabbit plush with the rainbow stripe on the tummy clearly visible from the front. |
| Anyone else | Describe anything that sticks out (ears, wings, horn, tail) and say it must not touch the body. |

**Tips that make TRELLIS models much better**
- Gaps matter: ears, arms, wings and tails that touch the body get melted together. Ask for a small gap.
- One toy per picture, no props in hands (Claude adds swords, guns etc. in the game).
- If the model comes out lumpy, try a second picture from a slightly different angle.
