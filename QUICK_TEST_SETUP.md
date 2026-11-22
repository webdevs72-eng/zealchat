# Quick Test Account Setup (No SendChamp Needed)

## ⚡ Fastest Way: Firebase Console (5 minutes)

Follow this simple guide to create a test account:

👉 **READ**: [`docs/CREATE_TEST_USER_MANUAL.md`](docs/CREATE_TEST_USER_MANUAL.md)

### TL;DR - 3 Steps:

**Step 1:** Firebase Console → Authentication → Create user
- Email: `9037631196@zealchat.phone`
- Password: `Test@12345`
- Copy the User ID

**Step 2:** Firestore → `profiles` collection → Add document
- ID: (paste User ID from Step 1)
- Fields: username, full_name, phone_number, etc.

**Step 3:** Firestore → `users` collection → Add document
- ID: (same User ID)
- Fields: email, phone_number, kyc_step_1_completed: true

**Login in app:**
- Email: `9037631196@zealchat.phone`
- Password: `Test@12345`

✅ Done! Go straight to home screen

---

## What You Get

✅ Full app access
✅ No OTP needed
✅ No onboarding (KYC skipped)
✅ Can test all features
✅ Can create more users for testing chats

---

## Files Created for You

1. **`docs/CREATE_TEST_USER_MANUAL.md`** ← Start here!
2. `docs/TEST_ACCOUNT_SETUP.md` - Complete setup options
3. `QUICK_TEST_SETUP.md` - This file

---

## Next Steps

1. Open `docs/CREATE_TEST_USER_MANUAL.md` in your browser
2. Follow the 3 steps
3. Login in the app
4. Test the platform

When you're ready to deploy:
1. Fund SendChamp (₦1,000+)
2. Users will register via WhatsApp OTP
3. Everything else stays the same!
