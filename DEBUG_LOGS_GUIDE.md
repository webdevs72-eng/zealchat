# ZealChat Debug Logs Guide

## Console Log Locations for Debugging

When testing on web localhost, check the browser console (F12 → Console) for these debug logs:

### 1. **Chat Conversation Creation** 
**File:** `lib/features/chats/screens/new_chat_screen.dart`  
**Logs to watch:**
- `[DEBUG] Creating direct conversation between [userId] and [otherId]`
- `[DEBUG] Created conversation with ID: [convId]`
- `[DEBUG] Navigating to /chats/[convId]`
- `[DEBUG ERROR] Failed to create conversation: [error]`

**Expected flow:** When you click "Start Chat", you should see these logs in order.

---

### 2. **Conversation Loading**
**File:** `lib/features/chats/providers/chat_providers.dart`  
**Logs to watch:**
- `[DEBUG CONVERSATION] userId is null in conversationByIdProvider` (if auth fails)
- `[DEBUG CONVERSATION] Fetching conversation [convId] for user [userId]`
- `[DEBUG CONVERSATION] fetchConversation returned X rows`
- `[DEBUG CONVERSATION] ERROR: No rows returned for conversation [convId]` (if "not found" error)
- `[DEBUG CONVERSATION] Created Conversation: id=[id], name=[name]`

**What this tells you:** If you see "No rows returned", the issue is in the database - the conversation_members entry wasn't created.

---

### 3. **Status Tab**
**File:** `lib/features/status/screens/status_screens.dart`  
**Logs to watch:**
- `[DEBUG STATUS] Building StatusTabScreen`
- `[DEBUG STATUS] currentUserId: [userId]`
- `[DEBUG STATUS] myStatusAsync state: X my statuses`
- `[DEBUG STATUS] statusAsync state: X other statuses`

**What this tells you:** How many statuses are loaded and if the current user is identified.

---

### 4. **Data Bill Purchase**
**File:** `lib/features/bill_payments/screens/bill_detail_screens.dart`  
**Logs to watch:**
- `[DEBUG DATA] Validation failed - phone empty or no plan selected`
- `[DEBUG DATA] Starting purchase: phone=[phone], plan=[plan], network=[network]`
- `[DEBUG DATA] Processing purchase (simulated 2s delay)`
- `[DEBUG DATA] Purchase successful!`
- `[DEBUG DATA ERROR] Purchase failed: [error]`

**What this tells you:** Which step of the data purchase process is working/failing.

---

### 5. **Electricity Bill Payment**
**File:** `lib/features/bill_payments/screens/bill_detail_screens.dart`  
**Logs to watch:**
- `[DEBUG ELECTRICITY] Validation failed - meter or amount empty`
- `[DEBUG ELECTRICITY] Starting payment: meter=[meter], amount=[amount], provider=[provider], type=[type]`
- `[DEBUG ELECTRICITY] Processing payment (simulated 2s delay)`
- `[DEBUG ELECTRICITY] Payment successful!`
- `[DEBUG ELECTRICITY ERROR] Payment failed: [error]`

**What this tells you:** Which step of the electricity payment process is working/failing.

---

### 6. **Admin Navigation**
**File:** `lib/app/main_screen.dart`  
**Logs to watch:**
- `[DEBUG ADMIN] Building AdminMenuSection - isAdmin: [true/false]`
- `[DEBUG ADMIN] User is not admin, hiding menu` (if not admin)
- `[DEBUG ADMIN] Displaying admin menu`
- `[DEBUG ADMIN] Navigating to /admin/dashboard` (or other admin route)
- `[DEBUG ADMIN] Navigating to /admin/merchants`
- `[DEBUG ADMIN] Navigating to /admin/orders`
- `[DEBUG ADMIN] Navigating to /admin/disputes`
- `[DEBUG ADMIN] Navigating to /admin/withdrawals`
- `[DEBUG ADMIN] Navigating to /admin/announcements`
- `[DEBUG ADMIN] Navigating to /admin/settings`

**What this tells you:** If admin menu appears and which route was clicked.

---

### 7. **Search Field**
**File:** `lib/features/home/screens/store_tab_screen.dart`  
**Logs to watch:**
- `[DEBUG SEARCH] Search submitted: "[query]"`
- `[DEBUG SEARCH] Navigating to /search?q=[encodedQuery]`
- `[DEBUG SEARCH] Query is empty, not navigating`

**What this tells you:** Whether search field is receiving input and navigating correctly.

---

### 8. **Router Navigation**
**File:** `lib/app/router.dart`  
**Logs to watch:**
- `[DEBUG ROUTER] Redirect from [path] to [redirectPath]`
- `[DEBUG ROUTER] Building SplashScreen`
- `[DEBUG ROUTER] Building LoginScreen`

**What this tells you:** Navigation redirects and which screens are being built.

---

## How to Use This

1. **Run on web localhost:** `flutter run -d chrome`
2. **Open browser DevTools:** Press `F12` → Go to **Console** tab
3. **Perform an action** (e.g., create conversation, post status, pay bill)
4. **Look for the corresponding debug logs** (search for `[DEBUG]` in the console)
5. **Copy the console output** and share with me to diagnose the issue

---

## Example Debug Session

**Action:** Create a new conversation  
**Expected Console Output:**
```
[DEBUG] Creating direct conversation between user123 and user456
[DEBUG] Created conversation with ID: conv789
[DEBUG] Navigating to /chats/conv789
[DEBUG ROUTER] Redirect from / to /home
[DEBUG CONVERSATION] Fetching conversation conv789 for user user123
[DEBUG CONVERSATION] fetchConversation returned 1 rows
[DEBUG CONVERSATION] Created Conversation: id=conv789, name=John Doe
```

**If you see "No rows returned":**
```
[DEBUG] Created conversation with ID: conv789
[DEBUG] Navigating to /chats/conv789
[DEBUG CONVERSATION] Fetching conversation conv789 for user user123
[DEBUG CONVERSATION] fetchConversation returned 0 rows
[DEBUG CONVERSATION] ERROR: No rows returned for conversation conv789
```
→ This means the database operation failed

---

## Copy Format for Sharing Logs

When sharing logs with me, please use this format:

```
ACTION: [What you did - e.g., "Clicked Start Chat"]
EXPECTED: [What should happen]
CONSOLE OUTPUT:
[Paste all console logs here]
RESULT: [What actually happened - e.g., "Got 'Conversation not found' error"]
```
