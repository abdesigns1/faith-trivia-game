# Faith Trivia

A Next.js game app for church game nights. The playable library includes Bible Trivia, Who Am I?, Complete the Scripture, Spin the Wheel, Guess the Bible Story, and Church Feud. Each supports solo and private room play, with guest or account entry, timed rounds, results, and server-controlled scoring. Bible Trivia supports up to 50 distinct questions; the other games have ten-question starter banks. Church Feud uses a curated Faith Trivia house board, not survey data. General Knowledge games are planned. See the [project documentation](PROJECT.md).

## Local setup

1. Run `npm install`.
2. Copy `.env.example` to `.env.local` and add the Supabase project URL and **publishable key**. Never put a secret or service-role key in a `NEXT_PUBLIC_` variable.
3. In Supabase Dashboard → Authentication → Providers → Anonymous Sign-Ins, enable **Anonymous Sign-Ins** for Quick Play and **Manual Linking** for turning a guest into an account. Email sign-in also needs the Email provider enabled. Add `http://localhost:3000/auth/callback` to Auth redirect URLs if email confirmation is enabled.
4. Run `npm run dev` and open [http://localhost:3000](http://localhost:3000).

The connected project has the schema, 50 published Bible Trivia questions, and ten-question starter banks for the new games. Local SQL migrations are in `supabase/migrations`. The game never sends an answer key until its question is closed; the database owns deadlines and scores. Returning to the app can restore the current session. Bible Trivia solo results are saved to account history; the new games currently record journey milestones in this browser. Guests can add an email to their anonymous player identity from the profile screen. Registered players can review their Bible Trivia solo results.

On a phone, use **Add to Home Screen** to open the app in standalone mode with its own icon, safe-area spacing, and bottom navigation. The game still needs an internet connection to reach Supabase.

## Checks

Run `npm run format:check`, `npm run lint`, and `npm run build`. Use `npm run format` to apply Prettier to code. The UI is organized under `src/components` and `src/features`; global styles are split by concern in `src/styles`. Test guest and account flows on localhost before deploying to Vercel.
