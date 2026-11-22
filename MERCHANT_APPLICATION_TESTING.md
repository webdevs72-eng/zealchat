# Merchant Application System Testing Guide

## Overview
This guide walks through testing the complete merchant application workflow: submission → admin review → approval/rejection.

---

## Prerequisites
- ✅ 8 test categories already inserted (Electronics, Fashion, Food & Beverages, etc.)
- ✅ Categories visible in Supabase: `SELECT * FROM public.categories;`
- ✅ RLS disabled on all tables
- ✅ MerchantApplicationScreen recreated with validation

---

## Part 1: Test Merchant Application Submission

### Step 1: Navigate to Merchant Application Screen
1. Run app: `flutter run -d chrome`
2. Login with any user account
3. Navigate to the merchant application screen (should be in main nav or settings)

### Step 2: Fill Out Application Form
Fill in the following test data:

**Required Fields:**
- **Business Name**: "Tech Innovation Store" (3-100 chars)
- **Business Category**: Select "Electronics"

**Optional Fields:**
- **Business Description**: "We sell the latest tech gadgets and electronics at competitive prices"
- **Business Address**: "123 Tech Plaza, Lagos, Nigeria"
- **Business Email**: "tech@store.example.com"
- **Business Phone**: "+234 701 234 5678"
- **Logo**: Upload any image file (will be compressed to 500x500)
- **Banner**: Upload any image file (will be compressed to 1200x800)

### Step 3: Submit Application
1. Click "Submit Application" button
2. **Expected behavior:**
   - Form validates all required fields
   - Email format validated (must have @ and .)
   - Phone validated (7+ digits)
   - Business name validated (3-100 chars)
   - Images uploaded to Supabase Storage
   - Success snackbar appears: "Application submitted successfully!"
   - App navigates to `/home` after 500ms delay
3. **Check console log** for:
   ```
   [DEBUG] Creating merchant application...
   [CHAT_SERVICE] Merchant created with ID: <uuid>
   [DEBUG] Uploading business logo...
   [DEBUG] Logo uploaded: https://...
   [DEBUG] Uploading business banner...
   [DEBUG] Banner uploaded: https://...
   [DEBUG] Updating merchant media URLs...
   [DEBUG] Merchant application completed successfully
   ```

### Step 4: Verify in Supabase
Go to Supabase Dashboard → SQL Editor and run:

```sql
-- Check merchant record was created
SELECT id, business_name, status, category_id, submitted_at, business_logo_url, business_banner_url 
FROM public.merchants 
WHERE business_name = 'Tech Innovation Store'
ORDER BY created_at DESC 
LIMIT 1;
```

**Expected result:**
```
{
  "id": "<your-user-id>",
  "business_name": "Tech Innovation Store",
  "status": "pending",
  "category_id": "11111111-1111-1111-1111-111111111111",  // Electronics UUID
  "submitted_at": "2026-07-29T12:34:56.789Z",
  "business_logo_url": "https://...",
  "business_banner_url": "https://..."
}
```

---

## Part 2: Test Error Handling

### Test Missing Required Fields
1. Navigate to merchant application screen again
2. Leave "Business Name" empty
3. Click "Submit Application"
4. **Expected**: Error message displays at top: "Please fill in all required fields correctly"

### Test Invalid Email
1. Fill "Business Email" with: "invalid-email"
2. Click "Submit Application"
3. **Expected**: Error message: "Please enter a valid email address"

### Test Invalid Phone
1. Fill "Business Phone" with: "12345" (only 5 digits)
2. Click "Submit Application"
3. **Expected**: Error message: "Please enter a valid phone number"

### Test Missing Category
1. Fill all required fields
2. Leave "Business Category" unselected
3. Click "Submit Application"
4. **Expected**: Error message: "Please select a category"

### Test Oversized Image
1. Try to upload an image larger than 5MB
2. **Expected**: Error snackbar: "Image must be less than 5MB"

---

## Part 3: Test Admin Approval/Rejection Flow

### Step 1: Access Admin Merchants Screen
1. Login as an admin user (or create one)
2. Navigate to Admin → Merchant Management (AdminMerchantsScreen)
3. Click "Pending" tab
4. You should see "Tech Innovation Store" listed

### Step 2: Approve Application
1. Find the "Tech Innovation Store" merchant card
2. Click "Approve" button
3. **Expected behavior:**
   - Loading spinner appears briefly
   - Success snackbar: "Merchant approved!"
   - Merchant status changes to "approved"
   - Card moves to "Approved" tab when you refresh
4. **Check console log** for approval event

### Step 3: Verify Merchant Approved in Database
Run this SQL:

```sql
SELECT id, business_name, status, reviewed_at, reviewed_by, rejection_reason 
FROM public.merchants 
WHERE business_name = 'Tech Innovation Store';
```

**Expected result:**
```
{
  "id": "<user-id>",
  "business_name": "Tech Innovation Store",
  "status": "approved",
  "reviewed_at": "2026-07-29T12:35:00.000Z",
  "reviewed_by": "<admin-user-id>",
  "rejection_reason": null
}
```

### Step 4: Test Rejection Flow
1. Submit another application with: "Test Reject Store"
2. In Admin screen, click "Reject" button
3. Dialog appears asking for rejection reason
4. Enter reason: "Business address not verifiable"
5. Click "Reject" button in dialog
6. **Expected:**
   - Success snackbar: "Merchant rejected"
   - rejection_reason field populated in database
   - Merchant moves to "Rejected" tab

**Verify in database:**
```sql
SELECT status, rejection_reason 
FROM public.merchants 
WHERE business_name = 'Test Reject Store';
```

Result should show:
```
{
  "status": "rejected",
  "rejection_reason": "Business address not verifiable"
}
```

### Step 5: Test Suspension (Approved Only)
1. In Admin → Approved tab, find an approved merchant
2. Click "Suspend" button
3. **Expected:**
   - Success snackbar: "Merchant suspended"
   - Status changes to "suspended"
   - Merchant disappears from "Approved" tab

---

## Part 4: End-to-End Flow Verification

### Complete Flow Test
1. **Submit**: New merchant application "E-Commerce Hub"
   - All fields filled correctly
   - Images uploaded
   - Status in DB: `pending`

2. **Approve**: Admin approves the application
   - Status changes to `approved`
   - reviewed_at and reviewed_by populated

3. **Verify in Store Tab**: 
   - Navigate to home store tab (StoreTabScreen)
   - Approved merchant "E-Commerce Hub" appears in merchant list
   - Merchant logo displays correctly
   - Merchant can be selected to view products

4. **Verify in Merchant Dashboard**:
   - Approved merchant can login and see merchant dashboard
   - Can add products to their store
   - Products visible to customers

---

## Common Issues & Solutions

| Issue | Cause | Solution |
|-------|-------|----------|
| "infinite recursion" error | RLS policies still enabled | Run: `ALTER TABLE merchants DISABLE ROW LEVEL SECURITY;` |
| Image upload fails | File size > 5MB | Reduce image size or check compression |
| Merchant not appearing in DB | Merchant table corrupted | Check RLS is disabled, verify foreign keys |
| Admin can't see pending merchants | Admin user not created properly | Verify admin_users table has user record |
| Status not updating | Cache not invalidated | Refresh admin screen or restart app |

---

## Database Queries for Verification

### All merchant applications (all statuses)
```sql
SELECT id, business_name, status, submitted_at, reviewed_at, rejection_reason
FROM public.merchants
ORDER BY created_at DESC;
```

### Pending applications only
```sql
SELECT id, business_name, category_id, submitted_at
FROM public.merchants
WHERE status = 'pending'
ORDER BY submitted_at ASC;
```

### Approved merchants
```sql
SELECT id, business_name, is_featured, rating, total_reviews
FROM public.merchants
WHERE status = 'approved'
ORDER BY rating DESC;
```

### Merchant with all details
```sql
SELECT *
FROM public.merchants
WHERE business_name = 'Tech Innovation Store';
```

---

## Success Criteria Checklist

- [ ] Application form submits without errors
- [ ] Merchant record created with status='pending'
- [ ] Logo/banner images uploaded and URLs stored
- [ ] Category selected correctly (FK references correct UUID)
- [ ] Admin can see pending applications
- [ ] Admin can approve application (status→'approved', reviewed_at set)
- [ ] Admin can reject application (rejection_reason populated)
- [ ] Approved merchant appears in store tab
- [ ] All validation rules working (email, phone, business name length)
- [ ] Error messages display correctly for invalid input
- [ ] Success messages display on submission
- [ ] Suspension works on approved merchants

---

## Notes
- Each user can only have ONE merchant record (id = user_id, enforced by schema)
- Merchant logos stored at: `merchant_media/{merchant_id}/logo.{ext}`
- Merchant banners stored at: `merchant_media/{merchant_id}/banner.{ext}`
- All timestamps in UTC with timezone (TIMESTAMPTZ)
- Status workflow: draft → pending → under_review → approved → suspended/rejected/archived
