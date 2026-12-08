# Faith Trivia

A Next.js game app for church game nights. It includes a playable solo Bible Trivia game, guest and account entry, timed rounds, results, and Supabase group rooms for Bible Trivia and Who Am I?. Solo players and group hosts can choose Easy, Medium, or Hard difficulty, up to 50 Bible Trivia questions (10 for Who Am I?), and 5–120 seconds per question. Longer Bible Trivia runs draw from all difficulty banks, starting with the selected level. Solo players can leave an unfinished game. General Knowledge games are planned. See the [project documentation](PROJECT.md).

## Local setup

1. Run `npm install`.
2. Copy `.env.example` to `.env.local` and add the Supabase project URL and **publishable key**. Never put a secret or service-role key in a `NEXT_PUBLIC_` variable.
3. In Supabase Dashboard → Authentication → Providers → Anonymous Sign-Ins, enable **Anonymous Sign-Ins** for Quick Play and **Manual Linking** for turning a guest into an account. Email sign-in also needs the Email provider enabled. Add `http://localhost:3000/auth/callback` to Auth redirect URLs if email confirmation is enabled.
4. Run `npm run dev` and open [http://localhost:3000](http://localhost:3000).

The connected project already has the schema and 30 published Bible Trivia questions. Local SQL migrations are in `supabase/migrations`. The game never sends an answer key until its question is closed; the database owns deadlines, scores, and results. Returning to the app can restore the current session. Guests can save their progress from the result or profile screen by adding an email, confirming it, and setting a password on the same player identity. Registered players can review their recent results.

On a phone, use **Add to Home Screen** to open the app in standalone mode with its own icon, safe-area spacing, and bottom navigation. The game still needs an internet connection to reach Supabase.

## Checks

Run `npm run format:check`, `npm run lint`, and `npm run build`. Use `npm run format` to apply Prettier to code. The UI is organized under `src/components` and `src/features`; global styles are split by concern in `src/styles`. Test guest and account flows on localhost before deploying to Vercel.
