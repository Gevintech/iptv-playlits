# Connect Repair Link to Firebase

Open <https://console.firebase.google.com> and choose **repair-link-b43cc**.
Email login and the database are already on.

## 1. Publish the security rules (needed)

1. Go to **Firestore Database → Rules**.
2. Delete what is there. Paste everything from `firebase/firestore.rules`.
3. Tap **Publish**.

Until you do this, the app says "Could not load this".

## 2. Make yourself the admin (needed)

1. Open the **users app** and sign up.
2. Open the **admin app**. Log in with the same email and password.
3. It shows your ID. Tap **Copy ID**.
4. In Firebase go to **Firestore Database → Data → Start collection**.
   - Collection ID: `admins`
   - Document ID: paste your ID
   - Field: `role`, value: `owner`
5. Tap **Save**, then tap **Check again** in the admin app.

## 3. Fill the app (needed)

In the admin app tap **Fill my app**. This adds brands, part types, folders
and basic guides. Then add your own lists: **Parts lists → Paste list**.
Lists sort themselves by brand from the phone names.

For diagrams: add the phone in **Phones**, then **Files & guides → Add many**.
Choose the phone, the section and all its PDFs at once (needs Storage, step 4).

## Secret codes

The S-Codes page already has codes for the well-known brands. To add your own,
open **Brands**, choose the brand, and write one code on each line under
**Secret codes**: `*#06# = Shows the IMEI number`.

## Links, terms and privacy

In the admin app open **Settings & ads** and fill in your WhatsApp number,
WhatsApp channel link, Telegram name and Play Store link. The Home and More
pages use them. Read the built-in terms and privacy policy, and paste your own
text there if you want to change them.

## Guides and tips

Mobile Tips, Repair Guides, Abbreviations, DC Readings and Multimeter are built
into the app. To add more, make a folder with exactly the same name in
**Folders** and put your files in it.

## After an update

If the admin app shows **Update my app**, tap it once. It adds new part types
and brands and keeps everything you made.

## 4. Uploading photos and PDFs (optional)

Firebase asks for a bank card (the Blaze plan) before it stores files.

- **With it:** turn on **Storage**, then paste `firebase/storage.rules` into
  **Storage → Rules** and publish.
- **Without it:** upload files to Google Drive, share them with "Anyone with
  the link", and paste the link in the admin app.

## 5. Fix the package name (before the Play Store)

The Android app in Firebase is registered as `Com.gevintech.repairlink`, with a
capital C. The real name is all lowercase. In **Project settings → Add app →
Android**, register `com.gevintech.repairlink`, then put the new
`mobilesdk_app_id` in `packages/repair_core/lib/src/firebase_config.dart`.
