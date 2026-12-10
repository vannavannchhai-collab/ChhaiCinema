# ChhaiCinema (iOS Movie Streaming App)

A native SwiftUI movie & drama streaming app with an in-app Admin Upload tab and GitHub Actions unsigned `.ipa` builder.

## 1. Setup Free Backend (Supabase)
1. Create a free project at https://supabase.com
2. Open **SQL Editor**, paste the contents of `supabase_setup.sql`, and click **Run**.
3. Go to **Project Settings -> API** and copy:
   - **Project URL**
   - **anon public** key
4. Open `ChhaiCinema/Config.swift` and replace:
   - `supabaseURL`
   - `supabaseAnonKey`
   - `adminPIN` (default `"1234"`)

## 2. Build `.ipa` with GitHub Actions
1. Push this folder to a GitHub repository.
2. Go to the **Actions** tab in GitHub -> **Build Unsigned iOS IPA**.
3. Once finished, download **ChhaiCinema-unsigned-ipa** from Artifacts and sign/install with ESign, AltStore, or TrollStore.
