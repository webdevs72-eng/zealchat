# Bill Payment System - UI/UX Backup Specifications

## Purpose
This document preserves all UI/UX specifications from the OLD bill payment system so we can recreate the EXACT same user experience with the NEW backend architecture.

---

## 🎨 Color Scheme & Theme

### Light Mode
- Background: `AppColors.bgLight`
- Surface: `AppColors.surfaceLight`
- Card: `AppColors.cardLight`
- Border: `AppColors.borderLight`
- Text Primary: `AppColors.textPrimary`
- Text Secondary: `AppColors.textSecondary`

### Dark Mode
- Background: `AppColors.bgDark`
- Surface: `AppColors.surfaceDark`
- Card: `AppColors.cardDark`
- Border: `AppColors.borderDark`
- Text Primary: `AppColors.textPrimaryDark`
- Text Secondary: `AppColors.textSecondaryDark`

### Accent Colors
- Primary: `AppColors.primary`
- Warning: `AppColors.warning`
- Success: Green (for completed transactions)
- Error: Red (for failed transactions)

---

## 📱 SCREEN 1: Bill Payments Hub Screen

### File Reference
`lib/features/bill_payments/screens/bill_payments_screen.dart`

### Layout Structure
```
AppBar (pinned)
  ├─ Title: "Bills & Utilities"
  └─ Font: 22px, Weight: 800, Letter Spacing: -0.5

CustomScrollView
  ├─ SliverAppBar (pinned)
  ├─ CarouselAdsWidget (optional promotional carousel)
  ├─ Section Header: "Select Service" (17px, Weight: 700)
  └─ Grid Layout (3 columns)
      ├─ Card 1: Airtime
      ├─ Card 2: Data
      ├─ Card 3: Electricity
      ├─ Card 4: Cable TV
      ├─ Card 5: Betting
      ├─ Card 6: Recharge Pins
      ├─ Card 7: Airtime to Cash
      ├─ Card 8: Water (Coming Soon)
      ├─ Card 9: Stablecoin (Coming Soon)
      └─ Card 10: Virtual Card (Coming Soon)
```

### Bill Category Cards
**Dimensions:**
- Grid: 3 columns
- Main Spacing: 12px
- Cross Spacing: 12px
- Child Aspect Ratio: 0.95
- Border Radius: 16px
- Border Width: 1px

**Card Structure:**
```
Container (rounded 16px)
  └─ Column (centered)
      ├─ Icon Container (48x48)
      │   ├─ Background: accent.withAlpha(0.12)
      │   ├─ Border Radius: 14px
      │   └─ Icon: 24px
      ├─ Spacing: 8px
      └─ Label Text
          ├─ Font Size: 12px
          ├─ Font Weight: 500
          ├─ Max Lines: 2
          └─ Text Align: Center
```

**Coming Soon Badge:**
- Position: Top-right corner (8px from edges)
- Background: `warning.withAlpha(0.2)`
- Border: `warning.withAlpha(0.4)`, 1px
- Border Radius: 8px
- Padding: 6px horizontal, 2px vertical
- Text: "Soon" (9px, Weight: 600)

### Icons & Colors by Category
```dart
Airtime:         Icons.phone_android_rounded    | Color: Blue
Data:            Icons.wifi_rounded             | Color: Green
Electricity:     Icons.flash_on_rounded         | Color: Orange
Cable TV:        Icons.tv_rounded               | Color: Purple
Betting:         Icons.sports_soccer_rounded    | Color: Red
Recharge Pins:   Icons.credit_card_rounded      | Color: Teal
Airtime to Cash: Icons.currency_exchange        | Color: Amber
Water:           Icons.water_drop_rounded       | Color: Cyan
Stablecoin:      Icons.attach_money_rounded     | Color: Green
Virtual Card:    Icons.credit_card_rounded      | Color: Indigo
```

### Navigation Routes
```dart
Airtime         → '/bills/airtime'
Data            → '/bills/data'
Electricity     → '/bills/electricity'
Cable TV        → '/bills/cable'
Betting         → '/bills/betting'
Recharge Pins   → '/bills/recharge-pins'
Airtime to Cash → '/bills/airtime-to-cash'
Water           → SnackBar: "Coming Soon!"
Stablecoin      → SnackBar: "Coming Soon!"
Virtual Card    → SnackBar: "Coming Soon!"
```

---

## 📱 SCREEN 2: Airtime Detail Screen

### File Reference
`lib/features/bill_payments/screens/bill_detail_screens.dart` (AirtimeBillScreen)

### Layout Structure
```
AppBar
  ├─ Leading: Back button (arrow_back_ios_new_rounded)
  └─ Title: "Airtime Top-Up"

Body (SingleChildScrollView, padding: 16px)
  ├─ Section: Network Selection
  │   ├─ Label: "Network" (14px, Weight: 600)
  │   └─ Wrap (spacing: 8px)
  │       ├─ MTN chip
  │       ├─ Airtel chip
  │       ├─ Glo chip
  │       └─ Etisalat chip
  │
  ├─ Section: Phone Number
  │   ├─ Label: "Phone Number" (14px, Weight: 600)
  │   └─ TextField
  │       ├─ Hint: "08012345678"
  │       ├─ Keyboard: Phone
  │       └─ Border Radius: 12px
  │
  ├─ Section: Amount
  │   ├─ Label: "Amount" (14px, Weight: 600)
  │   └─ TextField
  │       ├─ Hint: "₦50 - ₦50,000"
  │       ├─ Prefix: "₦ "
  │       ├─ Keyboard: Number
  │       └─ Border Radius: 12px
  │
  ├─ Quick Amount Buttons (optional)
  │   └─ Row: [₦100, ₦200, ₦500, ₦1000]
  │
  └─ Continue Button
      ├─ Full width
      ├─ Height: 50px
      ├─ Border Radius: 12px
      ├─ Background: Primary color
      └─ Text: "Continue" (White, 16px, Weight: 600)
```

### Network Selection Chips
**Selected State:**
- Background: `AppColors.primary`
- Text: White
- Border: Primary color

**Unselected State:**
- Background: Card color (dark/light)
- Text: Text primary color
- Border: Border color (dark/light)

**Chip Style:**
- Padding: 14px horizontal, 8px vertical
- Border Radius: 20px
- Border Width: 1px
- Font Size: 12px
- Font Weight: 600

### TextField Style
- Filled: true
- Fill Color: Card color (dark) or White (light)
- Border Radius: 12px
- Border Side: Border color (dark/light)
- Enabled Border: Same as border

### Validation Rules
- Phone: Must be 11 digits, starts with 0
- Amount: Min ₦50, Max ₦50,000
- Network: Required (default: MTN)

---

## 📱 SCREEN 3: Data Detail Screen

### Layout (Similar to Airtime)
```
AppBar: "Buy Data"

Body
  ├─ Network Selection (chips)
  ├─ Phone Number (text field)
  ├─ Data Plan Dropdown/List
  │   └─ Shows: Plan name, Data amount, Price
  └─ Continue Button
```

### Data Plan Display Format
```
Plan Card:
  ├─ Plan Name (e.g., "1GB Daily")
  ├─ Data Amount (e.g., "1GB")
  ├─ Validity (e.g., "1 Day")
  └─ Price (e.g., "₦300")
```

---

## 📱 SCREEN 4: Electricity Detail Screen

### Layout
```
AppBar: "Pay Electricity Bill"

Body
  ├─ Provider Dropdown
  │   └─ Options: IKEDC, EKEDC, AEDC, PHEDC, etc.
  │
  ├─ Meter Type Selection
  │   ├─ Chip: "Prepaid"
  │   └─ Chip: "Postpaid"
  │
  ├─ Meter Number Field
  │   └─ With "Validate" button
  │
  ├─ Customer Info Card (after validation)
  │   ├─ Name: [Customer Name]
  │   ├─ Address: [Customer Address]
  │   └─ Meter Type: [Prepaid/Postpaid]
  │
  ├─ Amount Field
  │   └─ Hint: "₦1,000 - ₦100,000"
  │
  └─ Continue Button
```

### Validation Flow
1. User enters meter number
2. Click "Validate" button
3. Loading indicator appears
4. Backend validates meter
5. Customer info card displays with animation
6. Amount field becomes enabled

---

## 📱 SCREEN 5: Cable TV Detail Screen

### Layout
```
AppBar: "Pay Cable TV"

Body
  ├─ Provider Selection
  │   ├─ DSTV
  │   ├─ GOTV
  │   └─ Startimes
  │
  ├─ Smartcard Number Field
  │   └─ With "Validate" button
  │
  ├─ Customer Info Card (after validation)
  │   ├─ Name: [Customer Name]
  │   └─ Current Plan: [Active Plan]
  │
  ├─ Subscription Plan Dropdown
  │   └─ Shows: Plan name, Duration, Price
  │
  └─ Continue Button
```

---

## 📱 SCREEN 6: Betting Detail Screen

### Layout
```
AppBar: "Fund Betting Account"

Body
  ├─ Betting Provider Selection
  │   ├─ Bet9ja
  │   ├─ 1xBet
  │   ├─ Sporty Bet
  │   └─ Bet365
  │
  ├─ Customer ID Field
  │   └─ Hint: "Enter your betting account ID"
  │
  ├─ Amount Field
  │   └─ Hint: "₦100 - ₦500,000"
  │
  └─ Continue Button
```

---

## 📱 SCREEN 7: Purchase Summary Screen

### File Reference
`lib/features/bill_payments/screens/purchase_summary_screen.dart`

### Layout Structure
```
AppBar
  ├─ Leading: Back button
  └─ Title: "Review & Pay"

Body (SingleChildScrollView)
  ├─ Transaction Summary Card
  │   ├─ Icon with accent background
  │   ├─ Transaction Type Header
  │   └─ Details List
  │       ├─ Network/Provider
  │       ├─ Phone/Meter/Smartcard
  │       ├─ Amount
  │       ├─ Service Charge
  │       └─ Total Amount
  │
  ├─ ZealPoints Redemption Widget (optional)
  │   ├─ Available Points Display
  │   ├─ Points Slider
  │   └─ Discount Calculation
  │
  ├─ Wallet Balance Card
  │   ├─ Current Balance
  │   ├─ After Transaction Balance
  │   └─ Warning if insufficient
  │
  ├─ PIN Entry Section
  │   ├─ Label: "Enter Transaction PIN"
  │   └─ 4-Digit PIN Input (circles)
  │       ├─ 4 TextField circles
  │       ├─ Auto-focus next
  │       └─ Backspace support
  │
  └─ Confirm Payment Button
      ├─ Disabled until PIN complete
      ├─ Shows loading when processing
      └─ Text: "Confirm Payment"
```

### Transaction Summary Card Style
- Border Radius: 16px
- Padding: 20px
- Background: Card color
- Border: 1px border color
- Spacing between items: 12px

### Detail Row Format
```
Row
  ├─ Label (left)
  │   └─ Font: 14px, Weight: 400, Color: Text secondary
  └─ Value (right)
      └─ Font: 14px, Weight: 600, Color: Text primary
```

### PIN Input Circles
- Size: 50x50px each
- Border Radius: 25px (circular)
- Spacing: 12px
- Border: 2px border color
- Border Color (focused): Primary color
- Text: Center aligned, obscured (•)
- Font Size: 24px

### ZealPoints Widget
- Shows available points
- Slider to select points to use
- Shows discount amount in real-time
- Shows final amount after discount
- Toggle to enable/disable redemption

### Wallet Balance Display
```
Card
  ├─ Label: "Wallet Balance"
  ├─ Current: ₦10,000
  ├─ Deduct: -₦500
  ├─ Remaining: ₦9,500
  └─ Warning (if balance insufficient)
```

---

## 📱 SCREEN 8: Transaction Receipt Screen

### File Reference
`lib/features/bill_payments/screens/transaction_receipt_screen.dart`

### Layout Structure
```
AppBar
  ├─ Leading: Close button (X)
  └─ Title: "Transaction Receipt"

Body (Center)
  └─ Receipt Card
      ├─ Status Icon & Badge
      │   ├─ Success: Green checkmark
      │   ├─ Failed: Red X
      │   └─ Pending: Orange clock
      │
      ├─ Status Text
      │   └─ "Transaction Successful" / "Failed" / "Processing"
      │
      ├─ Transaction Details
      │   ├─ Reference Number
      │   ├─ Date & Time
      │   ├─ Type (Airtime/Data/etc.)
      │   ├─ Network/Provider
      │   ├─ Phone/Meter/Smartcard
      │   ├─ Amount
      │   ├─ Service Charge
      │   └─ Total Paid
      │
      ├─ Points Earned Badge (if applicable)
      │   └─ "+ 50 ZealPoints"
      │
      └─ Action Buttons
          ├─ Share Button
          ├─ Download PDF Button
          └─ Done Button
```

### Status Badge Colors
- **Success:** Green background, white text
- **Failed:** Red background, white text
- **Pending:** Orange background, white text
- **Processing:** Blue background, white text

### Receipt Card Style
- Max Width: 400px
- Border Radius: 20px
- Padding: 24px
- Background: Card color
- Elevation: 4

### Action Button Style
- Full width
- Height: 48px
- Border Radius: 12px
- Spacing: 12px between buttons

---

## 📱 SCREEN 9: Transaction History Screen

### Layout
```
AppBar: "Bill Payment History"

Body
  ├─ Filter Tabs (optional)
  │   ├─ All
  │   ├─ Airtime
  │   ├─ Data
  │   ├─ Electricity
  │   └─ Cable TV
  │
  └─ Transaction List
      └─ Transaction Cards
          ├─ Icon (category)
          ├─ Transaction Type
          ├─ Details (Phone/Meter)
          ├─ Amount
          ├─ Date
          └─ Status Badge
```

### Transaction Card Style
- Border Radius: 12px
- Padding: 16px
- Background: Card color
- Border: 1px border color
- Tap: Navigate to receipt screen

---

## 🎯 Common UI Components

### 1. Loading Indicator
```dart
CircularProgressIndicator(
  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
)
```

### 2. Error Display
```dart
Container with:
  - Red background (light)
  - Red border
  - Error icon
  - Error message text
  - Retry button (optional)
```

### 3. Success Snackbar
```dart
SnackBar(
  backgroundColor: Colors.green,
  content: Text("Transaction successful!"),
  duration: 3 seconds,
)
```

### 4. Network Image Avatar
```dart
CircleAvatar(
  radius: 24,
  backgroundColor: accent.withAlpha(0.1),
  child: Icon/Image(network logo),
)
```

### 5. Amount Display Format
```dart
"₦${NumberFormat('#,##0.00').format(amount)}"
```

### 6. Date Format
```dart
DateFormat('MMM dd, yyyy - hh:mm a').format(date)
Example: "Dec 20, 2024 - 03:45 PM"
```

---

## 🔄 User Flow Diagrams

### Complete Purchase Flow
```
1. Bill Payments Hub
   ↓ (User selects category)
2. Bill Detail Screen
   ↓ (User fills form)
   ↓ (Validation if needed)
   ↓ (Click Continue)
3. Purchase Summary Screen
   ↓ (Review details)
   ↓ (Optional: Use ZealPoints)
   ↓ (Enter PIN)
   ↓ (Click Confirm)
4. Processing (Loading)
   ↓ (Backend processes)
5. Transaction Receipt Screen
   ↓ (Success/Failed)
   ↓ (User can share/download)
6. Done (Return to hub)
```

### Validation Flow (Electricity/Cable)
```
1. User enters meter/smartcard number
   ↓
2. Click Validate button
   ↓
3. Loading indicator
   ↓
4a. Success: Show customer info card
   ↓
4b. Failed: Show error message
   ↓
5. Enable amount/plan selection
   ↓
6. Continue to summary
```

---

## 🎨 Animation Specifications

### 1. Screen Transitions
- Type: Slide from right
- Duration: 300ms
- Curve: easeInOut

### 2. Card Tap Animation
- Scale: 0.95
- Duration: 100ms

### 3. Loading Dots
- 3 dots
- Fade in/out sequentially
- Duration: 1500ms loop

### 4. Success Checkmark
- Scale up from 0 to 1
- Duration: 400ms
- Curve: elasticOut

### 5. Customer Info Card Reveal
- Fade in + Slide up
- Duration: 300ms
- Curve: easeOut

---

## 📐 Spacing & Sizing Standards

### Padding
- Screen edges: 16px
- Section spacing: 20-24px
- Card padding: 16-20px
- Button padding: 16px vertical

### Border Radius
- Cards: 12-16px
- Buttons: 12px
- Chips: 20px (fully rounded)
- Input fields: 12px

### Font Sizes
- Screen title: 22px
- Section headers: 17px
- Labels: 14px
- Body text: 14-15px
- Small text: 12px
- Tiny text: 10px

### Font Weights
- Bold titles: 700-800
- Section headers: 600-700
- Labels: 600
- Body text: 400-500
- Light text: 300-400

---

## 🚨 Validation & Error Messages

### Phone Number Validation
- Error: "Please enter a valid 11-digit phone number"
- Format: Must start with 0, 11 digits

### Amount Validation
- Min Error: "Minimum amount is ₦50"
- Max Error: "Maximum amount is ₦50,000"

### PIN Validation
- Error: "Invalid PIN. X attempts remaining"
- Locked: "Too many failed attempts. Please try again later"

### Insufficient Balance
- Error: "Insufficient wallet balance. Please fund your wallet."
- Action: Show "Fund Wallet" button

### Network Error
- Error: "Network error. Please check your connection and try again"
- Action: "Retry" button

### Validation Failed (Meter/Smartcard)
- Error: "Invalid meter/smartcard number. Please check and try again"

---

## 🎯 Key Interaction Patterns

### 1. Network/Provider Selection
- Tap chip/card to select
- Selected state: Primary color background
- Single selection (radio behavior)

### 2. Form Auto-Advance
- PIN input: Auto-focus next field
- Phone number: Auto-format as typed

### 3. Pull to Refresh
- Transaction history: Pull down to refresh

### 4. Swipe Actions
- Transaction cards: Swipe to view details

### 5. Bottom Sheet
- Used for: Plan selection, Provider selection
- Drag to dismiss
- Semi-transparent backdrop

---

## 📱 Responsive Considerations

### Portrait Mode
- Standard layout as described above

### Landscape Mode
- Side-by-side layout where applicable
- Reduce vertical spacing
- Adjust grid columns (3 → 4 or 5)

### Tablet
- Max width constraint: 600px
- Center content
- Increase font sizes slightly

---

## ♿ Accessibility

### Semantic Labels
- All buttons have semantic labels
- Form fields have labels
- Icons have descriptions

### Touch Targets
- Minimum: 48x48px
- Spacing: 8px between targets

### Color Contrast
- Text on background: WCAG AA compliant
- Interactive elements: Clear visual feedback

---

## 🎁 Special Features

### ZealPoints Integration
- Display available points
- Slider to select redemption amount
- Real-time discount calculation
- Clear display of final amount

### Promotional Carousel
- Auto-scroll every 5 seconds
- Manual swipe enabled
- Dots indicator
- Tap to view promotion details

### Beneficiary/Favorites
- Save frequently used numbers
- Quick access from dropdown
- Edit/Delete options

---

## Status: PHASE 3 COMPLETE ✅

**Summary:**
All UI/UX specifications have been documented including:
- 9 main screens with detailed layouts
- Color schemes and themes
- Component specifications
- Animation timings
- Validation rules
- User flows
- Interaction patterns

**Next:** PHASE 4 - Delete all backend old bill payment code
