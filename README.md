# RentProof

RentProof is an iOS app for college students moving into an apartment, dorm, or shared house. It helps them create an account, upload a lease PDF, review key lease items, confirm move-in payments, record room-by-room video evidence, assign each area a condition status, add notes, and set a monthly rent reminder.

## Stack

- SwiftUI
- iOS 17+
- Supabase Auth for email/password accounts
- Supabase Postgres for saved RentProof case data
- Supabase Storage for lease PDFs
- UserNotifications for local rent reminders
- UIKit camera picker for walkthrough videos

## Supabase Setup

1. Create a Supabase project.
2. In Supabase, open **SQL Editor** and run `supabase_schema.sql`.
3. Open **Project Settings > API** and copy the Project URL and anon public key.
4. In `RentProof/Resources/Info.plist`, replace `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_ANON_KEY`.
5. In **Authentication > Providers > Email**, keep email enabled. For quick testing, you can disable email confirmation.

## Current Screens

- Account creation/sign in
- Home progress dashboard
- Lease PDF upload and review checklist
- Move-in payment checklist
- Room walkthrough list
- Area detail with video, `Good` / `Alright` / `Bad` status, notes, and capture checklist
- Rent reminder setup
- Move-in summary

## Data Shape

Supabase stores one row per user in `public.rentproof_cases`:

```text
rentproof_cases
  user_id uuid primary key
  case_data jsonb
  updated_at timestamptz
```

Lease PDFs are stored in a private `leases` bucket under:

```text
{userId}/leases/{fileName}
```

The app saves walkthrough videos locally for now. The same Supabase Storage pattern can be reused later if video upload becomes part of the MVP.
