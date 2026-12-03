# Daily Bread Circle: going live with Supabase and Cloudflare

Time needed: about 45 minutes. Both services are free for this size.

## Part A. Supabase (the database and sign-in)

1. Go to supabase.com and sign up. Click **New project**.
   - Name: `daily-bread-circle`
   - Database password: click **Generate a password** and save it somewhere safe.
   - Region: pick the one closest to Rwanda (an Africa region if listed, otherwise Frankfurt or London).
   - Click **Create new project** and wait about 2 minutes.
2. Left menu > **SQL Editor** > **New query**. Open `supabase-setup.sql`, copy everything, paste it in, click **Run**. You should see "Success. No rows returned".
3. Click **Connect** at the top of the project (or go to **Project Settings > API Keys**). Copy two things:
   - **Project URL** (looks like `https://abcd1234.supabase.co`)
   - **Publishable key** (starts with `sb_publishable_`). If you only see an `anon` key, that works too.
   - Never copy the **secret** or **service_role** key into the app.

## Part B. Put your keys into the app

4. Unzip `daily-bread-circle.zip` into a folder. Open `index.html` in VS Code or Notepad. Near the top, fill in:
   ```js
   SUPABASE_URL: 'https://abcd1234.supabase.co',
   SUPABASE_ANON_KEY: 'sb_publishable_xxxxxxxx',
   APP_DOMAIN: 'dailybreadcircle.pages.dev'
   ```
   Keep the quote marks. Save the file.

## Part C. Cloudflare (the website)

5. Go to dash.cloudflare.com and sign up (free plan).
6. Left menu > **Workers & Pages** > **Create application** > **Get started** (next to "Import an existing Git repository" or under Pages) > **Drag and drop your files**.
7. Project name: `dailybreadcircle` (this becomes your address; if taken, try `dailybreadcircle-rw`). Click **Create project**.
8. Drag the whole folder in: `index.html`, `icon.svg`, `icon-192.png`, `icon-512.png`, `manifest.webmanifest`. Click **Deploy site**.
9. Your app is now at `https://dailybreadcircle.pages.dev` (or the name you chose). If the name differs, update `APP_DOMAIN` in step 4 and upload again (see Part F).

## Part D. Connect Supabase to your website address

10. Supabase > **Authentication** > **URL Configuration**:
    - **Site URL**: `https://dailybreadcircle.pages.dev`
    - **Redirect URLs** > **Add URL**: `https://dailybreadcircle.pages.dev/**`
    - Save.
11. Members sign up with an email and password and can start right away. So that they do not need an email link, turn off email confirmation: Supabase > **Authentication** > **Sign In / Providers** > **Email** > switch off **Confirm email** > Save.

## Part E. Test, then make yourself admin

12. On your phone, open your website address in Safari or Chrome. Tap **Create account**, enter your email and a password, then fill in your name, photo and age confirmation.
13. You are now inside the app.
14. Supabase > **SQL Editor** > **New query**, paste this with your email, click **Run**:
    ```sql
    update public.profiles set role = 'admin', status = 'approved'
    where id = (select id from auth.users where email = 'YOUR-EMAIL@example.com');
    ```
    Refresh the app. **Me** now shows Moderator tools and Admin.
15. Ask your 2 moderators to sign up. Then **Me > Admin**, search their names, tap **Make moderator**.
16a. Sharing: every card shows your short join link (for example `dailybreadcircle.pages.dev/?r=1a2b3c`) and a QR code at the bottom. When you tap **Send to WhatsApp**, the link is also added at the end of the message and copied, so on a WhatsApp or Instagram status you can paste it as a link sticker.
16. Install it like an app: in Chrome tap the menu (three dots) > **Add to Home screen**.

## Before inviting your 100 members

17. Email is now only used for "Forgot password". Supabase's built-in email only sends a few per hour. For 100 members, set up your own sender:
    Supabase > **Authentication** > **Emails** > **SMTP Settings**. Resend and Brevo both have free plans. Resend needs your own domain (for example `dailybreadcircle.com`).
18. Optional: in **Authentication > Emails > Templates**, edit the "Magic Link" email to say "Welcome to Daily Bread Circle".

## Part F. Updating the app later

Change the files, then Cloudflare > **Workers & Pages** > your project > **Create deployment** > drag the folder again > **Save and Deploy**. Members get the new version next time they open it.

## Own domain (optional)

Buy a domain (for example `dailybreadcircle.com`), then Cloudflare > your Pages project > **Custom domains** > **Set up a custom domain**. Afterwards, add the new address in Supabase step 10 and in `APP_DOMAIN`.

## If something goes wrong

- "Forgot password" link opens the wrong page: check step 10 matches your address exactly.
- After creating an account it says "Check your email once to confirm": step 11 (Confirm email) is still on.
- Someone misuses the community: a moderator can hide their posts or ban them from posting in **Me > Moderator tools**.
- You made your account earlier with an email link and have no password: on the sign in screen type your email and tap **Forgot password?**, then set a password from the email.
- "permission denied" or "relation does not exist": the SQL in step 2 did not finish. Run it again on a new project, or look for the first red error.
- No email arrives: check spam, wait a few minutes, or set up step 17.
- Photos do not upload: in Supabase > **Storage**, check that the `avatars` and `cards` buckets exist and are Public.

## Content

Lessons, daily verses, verse finder, greetings and groups are in the `CONTENT` section of `index.html`. Please check the 14 starter lessons before launch. Bible text is the World English Bible (public domain), loaded from bible-api.com.

## Updating to Version 1.4 (Bible friends, groups, messages, Learn more, nature scenes)

1. Supabase > **SQL Editor** > **New query**: paste the whole new `supabase-setup.sql` and click **Run**. This adds Bible friends (Bibleship), messages and member-made groups. It is safe to run again.
2. Upload the 5 app files to Cloudflare (**Create deployment** > drag the files > **Save and Deploy**).

What members can now do:
- Tap any verse (or **Learn more**) to read its setting, meaning, how to live it, related verses and the verses around it.
- **Community > Friends**: find people by name and send a Bibleship. Accepted friends appear under My Bible friends and can message each other.
- **Community > Groups > Create a group**: name, photo and purpose, then invite Bible friends. Invited friends choose Join or Decline. Group posts are only seen by members.
- New requests, invitations and messages appear at the top of the Community feed, with a red number on the Community tab.
- **Create > Frame > Nature scenes**: 23 painted scenes (mountains, lake, waterfall, sunsets, savanna, volcanoes, tea hills and more) that work with or without a photo.
- **Share** opens every app on the phone; **Save to Photos** keeps the card in the gallery. The join link is added below the card in the message, and the card carries the QR code.

## Updating to Version 1.5 (Moments, picture as background)

No database change. Upload the 5 app files to Cloudflare (**Create deployment** > drag the files > **Save and Deploy**).

What members can now do:
- **Create > Add a picture**: take a selfie, take a photo, or pick one from the phone, then choose **On the card** or **As the whole background**. Swap them any time.
- **Create > Moment**: 20 ready moments (Good morning, Blessed Sunday, Holiday, Birthday, Wedding, Graduation, New baby, Christmas and more), each with its own verse. Members can type their own title, like "Family day at Lake Kivu".
- **Share the moment** (Today screen and top of Create): take a photo or pick one, choose a verse, put it at the top, middle or bottom, then share. No frames or extra pictures, just the moment and God's Word.

## Updating to Version 1.6 (Scene gallery)

1. Supabase > **SQL Editor** > **New query**: paste the whole new `supabase-setup.sql` and click **Run**. This adds the scene gallery and a `scenes` photo bucket. Safe to run again.
2. Upload the 5 app files to Cloudflare (**Create deployment** > drag the files > **Save and Deploy**).

How it works:
- **Me > Scene gallery** (you and moderators): tap **Add photos**, pick many at once, name each place, tick the permission box, tap **Add**. They appear for everyone at once, credited "Photo: Daily Bread Photos" with the logo on every card.
- Members tap **Choose from the scene gallery** in Share the moment, or **Scene gallery** in Create. They can also send their own best photo; it waits in **Me > Scene gallery** under "Suggested by members" until you tap **Approve**. Their cards say "Photo: their name".
- **Pin to top** shows a scene first with a "Scene of the week" badge. **Hide** removes it from members without deleting it.

## Version 1.7: Studio (posts, stories and reels)

No database change. Upload the 5 app files to Cloudflare.

Moderators and admins see **Studio** on Today and in Me. Pick Post 3:4 (1080x1440), Story or Reel (1080x1920, also for TikTok and YouTube Shorts). Tools along the bottom: Verse, Photos (one or many), Text (12 fonts, size, Top/Middle/Bottom/Side, drag anywhere), Filter (13), Motion and Music (reels). Tap **Done**, then share to Instagram, TikTok, YouTube Shorts, WhatsApp, Save to Photos or Community. Cards show only the verse, the logo and "Daily Bread Circle". Music is composed on the phone and ends with the verse.

## Version 1.8: Studio editing tools

No database change. Upload the 5 app files to Cloudflare.

New in Studio: photos fill the frame (drag to choose the crop, pinch or slider to zoom), Presets (5 starters plus your own, saved on this phone), Emphasis (tap words or Auto pick; colour, bigger, highlight, underline), Adjust (light, contrast, warmth, colour, highlights, shadows, sharpen), Edge (colour, strength, hard or soft, depth, from all edges, bottom, top, top and bottom, or sides), Effects (16, up to 3 at once, moving in reels), Living photo (water ripple and tree sway areas), Theme of the week (Verse tool), music whose final chord lands when the verse finishes, and captions for Instagram, TikTok, YouTube Shorts (title and description) and WhatsApp.

## Version 1.9 and updating from now on

The app now lives on GitHub in `alexis194/dailybreadcircle-legal`, inside the `app` folder (the privacy page stays at the top of the repository, served by GitHub Pages). Cloudflare Pages is connected to that repository and `wrangler.toml` tells it to publish the `app` folder. Every change saved to the `main` branch goes live on dailybreadcircle.pages.dev by itself within about a minute. No more zip uploads.

Version 1.9: new home page and design; Create places the member's photo automatically (no layouts, no frames, Post or Status kept) and backgrounds come only from Daily Bread photos added in Me > Scene gallery. Share the moment still uses the member's own photo.
