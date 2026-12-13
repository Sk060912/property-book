# Property Book

A mobile web app (HTML + Supabase). Chosen over Expo because it needs no build or app store, and clients open links directly.

## Setup
1. Create a project at supabase.com.
2. SQL Editor: run `schema.sql` once.
3. Authentication > Users: add your email and password. Then turn off new sign-ups.
4. Put your project URL and anon key in `config.js` (this replaces `.env`).

## Deploy
Drag the folder onto Netlify Drop (app.netlify.com/drop), or use Vercel or Cloudflare Pages. Open the address on your phone and choose "Add to Home Screen".

## Test
1. Sign in, add a property, save.
2. Upload photos and a video, ticking "Approve for public book". Approve the cover too.
3. Open the book, go to the last page, publish, copy the link.
4. Open the link in a private window: no owner details or unapproved media should appear.
5. Send an enquiry and check it shows under the property.

## Not included yet
- Password-protected links
- Photo reordering (replace = delete, then upload)
- Grid/list toggle, per-field public/private switches (only price has one)
- Per-file percentage progress, image resizing, offline mode
- Separate profiles, amenities, documents, contacts and pricing tables (folded into four tables)

## Limits
- 50 MB per file here; your Supabase plan may set its own storage limits. Compress long videos.
- Signed media links last 1 hour, so reload an old tab. Already-issued links keep working until they expire, even after unpublishing.
- Link previews on WhatsApp and LinkedIn are generic.

