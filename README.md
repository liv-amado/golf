# Golf organizer: setup guide for beginners

This guide gets your golf app online with its own phone icon. Players can accept or decline without logging in. It takes about 30 minutes, and everything used is free.

## The three pieces

| Piece | What it does | Where it lives |
|---|---|---|
| **The app** | The screens you see: events, players, league table and so on. | These files, stored on **GitHub** |
| **The website** | Puts the app on the internet at a web address. | **GitHub Pages**, which is part of GitHub |
| **The database** | Keeps your players, events and scores safe. It's a Postgres database. | **Supabase** |

You'll set up the database first, then the app, then connect them.

---

## Step 1: Create the database (Supabase)

1. Go to **supabase.com** and click **Start your project**. Choose **Continue with GitHub**, so you don't need another password.
2. Click **New project**.
   - **Name:** `golf`
   - **Database password:** click **Generate a password**, then save it somewhere safe. You probably won't need it, but keep it anyway.
   - **Region:** pick the one closest to you, for example *East US*.
   - Click **Create new project** and wait about 2 minutes while it sets up.

## Step 2: Set up the tables and load your data

On the left of Supabase, click **SQL Editor**. It looks like a `>_` symbol. You'll run three files there. For each one, click **New query**, paste in the file's whole contents, and click **Run**.

1. **`supabase/1-setup.sql`** creates the table and the security rules. It should say *Success. No rows returned*.
2. **`2-import-my-data.sql`** loads your 79 players, their contact details, your events, scores and rules.
   - This file is private. I gave it to you separately, and it is **not** in the app folder.
   - Never upload it to GitHub, because it holds emails and phone numbers.
3. **`supabase/3-make-me-owner.sql`** makes you the owner.
   - Before you click Run, change `your-email@example.com` to the email you'll sign in with.

To check it worked, click **Table Editor** on the left, then **docs**. You should see rows for events, players and contacts.

## Step 3: Copy two settings into the app

1. In Supabase, click **Project Settings** (the gear at the bottom left).
2. Open **Data API** to find the **Project URL**, and **API Keys** to find the public key. Newer screens call it the **Publishable key**, which starts with `sb_publishable_`. Older ones call it **anon public**. Either one works. Older screens show the URL and key together on one page called **API**.
3. On your computer, open the app's **`config.js`** file in a plain text editor: TextEdit on a Mac, or Notepad on Windows.
4. Replace the two placeholder values:
   ```js
   SUPABASE_URL: 'https://abcdefgh.supabase.co',        // your Project URL
   SUPABASE_ANON_KEY: 'sb_publishable_...',             // your publishable (anon public) key
   ```
   Keep the quote marks around each value, then save the file.

> **Is it safe to put the key in the app?** Yes. The anon key is meant to be public. The rules from Step 2 decide what anyone can do with it. Visitors can read events and reply, but only signed-in admins can change things or see contact details.

## Step 4: Put the app on GitHub

1. Go to **github.com** and sign in. Click the **+** at the top right, then **New repository**.
   - **Repository name:** `golf`
   - Choose **Public**. Free websites on GitHub need a public repository. That's fine, because these files hold no personal data: your players live in Supabase.
   - Click **Create repository**.
2. On the next page, click the link **uploading an existing file**.
3. Drag in **everything** from the app folder: `index.html`, `config.js` (the one you just edited), `db.js`, `sw.js`, `manifest.webmanifest`, the three `.png` icons, `README.md`, `.gitignore` and the `supabase` folder.
4. Click **Commit changes** at the bottom.

## Step 5: Turn on the website

1. In your `golf` repository, click **Settings**, then **Pages** in the left menu.
2. Under **Build and deployment**, set **Source** to *Deploy from a branch*. Set **Branch** to *main* and the folder to */ (root)*, then click **Save**.
3. Wait 1 to 2 minutes and refresh the page. Your web address appears at the top, like:
   **`https://YOUR-GITHUB-NAME.github.io/golf/`**

That's your app's address. Open it, and you should see your events.

## Step 6: Let sign-in emails come back to your app

1. In Supabase, go to **Authentication**, then **URL Configuration**.
2. Set **Site URL** to your app's address from Step 5.
3. Under **Redirect URLs**, click **Add URL** and paste the same address. Save.

## Step 7: Sign in as the organizer

1. Open your app, go to **My profile**, pick your name, and click **That's me**.
2. Under **Organizers: sign in**, type the email you used in Step 2, part 3, and click **Email me a sign-in link**.
3. Open the email and click the link. You're back in the app as **admin**, and the New event, Invite and Defaults buttons appear.

## Step 8: Add the icon to your phone

- **iPhone:** open the app's address in **Safari**, tap the **Share** button (a square with an arrow), then **Add to Home Screen**.
- **Android:** open it in **Chrome**, tap the **⋮** menu, then **Add to Home screen** or **Install app**.

Share the address with your players and they can do the same.

---

## How it works day to day

- **Invites:** on an event's **Invite** tab, copy the addresses and message into your own email, as before. The link in the email opens the app.
- **Players reply without logging in:** the first time, they pick their name. After that it's one tap to **Accept** or **Decline**. Their phone remembers who they are.
  - Anyone with the link could reply for someone else. For a golf group that's normally fine, and you can always change a status on **Who's playing**.
- **Co-admins:** go to **Defaults**, then **Co-admins**, and pick a player. That player signs in on **My profile** using the email saved on their player profile.
- **Contact details** (emails and phones) are only visible to signed-in admins.

## Good to know

- **Free plan pause:** Supabase pauses a free project if nobody uses it for about a week. If the app ever says it can't load, sign in to supabase.com and click **Restore project**. Your data is kept.
- **Sign-in emails** come from Supabase. Only a few can be sent per hour, which is plenty for admins. Check your spam folder the first time.
- **Making changes later:** open the file on GitHub, click the pencil icon, edit it and commit. The website updates in a minute or two. You can also open this repository in **Claude Code** and ask for changes in plain English.

## What's in this folder

| File | What it is |
|---|---|
| `index.html` | The whole app: its screens and logic |
| `db.js` | Connects the app to the Supabase database |
| `config.js` | Your database address and public key (Step 3) |
| `manifest.webmanifest`, `sw.js`, `*.png` | Make it installable with the golf icon |
| `supabase/1-setup.sql` | Creates the database table and security rules |
| `supabase/3-make-me-owner.sql` | Makes you the owner |
