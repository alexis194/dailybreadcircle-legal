# Daily Bread Circle

- `index.html`: privacy and legal page (unchanged).
- `app/`: the Daily Bread Circle web app (Version 1.9: Studio, new home page and design). This is the folder Cloudflare Pages publishes.
- `setup/`: `supabase-setup.sql` (run in the Supabase SQL Editor) and `SETUP.md` (the go-live guide).

The app uses the Supabase publishable key only. Never add the secret or service_role key here.

## Automatic updates

Every change to `app/` on `main` is sent to Cloudflare Pages (dailybreadcircle.pages.dev) by `.github/workflows/deploy-app.yml`. It needs the repository secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.
