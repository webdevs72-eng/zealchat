# SendChamp Setup & Configuration for ZealChat

## Account Requirements

### 1. SendChamp Account Setup
- [Create SendChamp Account](https://app.sendchamp.com)
- Verify your email
- Complete your business profile

### 2. Fund Your Wallet
- **Critical**: Your SendChamp wallet must have sufficient balance
- Top up at least ₦1,000 NGN or equivalent for testing
- Production should maintain ₦10,000+ balance

⚠️ **Error 407**: "Low balance, fund your wallet" - means your account needs credits

### 3. Get Your API Key
1. Go to SendChamp Dashboard
2. Navigate to **API Keys**
3. Copy your **Live API Key** (starts with `sendchamp_live_`)
4. Format: `sendchamp_live_$2a$10$...`

### 4. Configure Sender ID
- **WhatsApp**: Use approved business account sender name
- **SMS**: Recommended 11-character sender ID (e.g., `SC-OTP`, `ZealChat`)
- Sender ID must be approved by SendChamp first

### 5. Test Your Setup

Use the test script:
```bash
dart test_sendchamp_otp.dart
```

The script will:
1. Check WhatsApp availability for your number
2. Send OTP via WhatsApp or SMS (whichever is available)
3. Prompt you to enter the 6-digit code
4. Verify the code with SendChamp API

## Configuration in ZealChat

### Firestore Setup

Create document at: `admin_settings/app_config`

```json
{
  "sendchamp_api_key": "sendchamp_live_$2a$10$0.D0oJ52K1uSimU49aASr.0aB3zMK1LgXJRJYUQf9xp4dQmXoN.rW",
  "sendchamp_sender_id": "SC-OTP"
}
```

### Environment Variables (Optional)

Create `.env` file:
```
SENDCHAMP_API_KEY=sendchamp_live_$2a$10$...
SENDCHAMP_SENDER_ID=SC-OTP
```

Then load in your app:
```dart
const sendchampApiKey = String.fromEnvironment('SENDCHAMP_API_KEY');
const sendchampSenderId = String.fromEnvironment('SENDCHAMP_SENDER_ID');
```

## Troubleshooting

### Error 401: Authentication Required
**Cause**: Invalid API key format or expired credentials

**Solution**:
1. Verify API key is copied correctly (no extra spaces)
2. Ensure it starts with `sendchamp_live_`
3. Check if key is still valid in SendChamp dashboard
4. Regenerate key if needed

### Error 407: Low Balance
**Cause**: Insufficient credits in SendChamp wallet

**Solution**:
1. Log in to SendChamp dashboard
2. Go to **Wallet** or **Billing**
3. Add credit (minimum ₦1,000 for testing)
4. Wait 2-3 minutes for balance to update
5. Try again

### Error 500: Server Error
**Cause**: SendChamp API server issue

**Solution**:
1. Check SendChamp status page
2. Wait a few minutes and retry
3. Contact SendChamp support if persists

### WhatsApp Shows "Not Available"
**Cause**: Phone number doesn't have WhatsApp or validation failed

**Solution**:
1. Ensure WhatsApp is installed on the phone
2. WhatsApp business account might be needed
3. Try with a different number
4. Fall back to SMS delivery

### OTP Not Received
**Cause**: Multiple possibilities - API issue, network, carrier filtering

**Solution**:
1. Check SMS spam folder
2. Check phone number format (should be +234...)
3. Verify sender ID is approved
4. Try SMS if WhatsApp fails
5. Check network connectivity on phone

## Testing Checklist

- [ ] SendChamp account created and verified
- [ ] Wallet funded with sufficient balance
- [ ] API key copied correctly to Firestore
- [ ] Sender ID configured
- [ ] Test script runs successfully
- [ ] WhatsApp validation works
- [ ] OTP sends via WhatsApp or SMS
- [ ] OTP received on test number
- [ ] OTP verification succeeds
- [ ] Phone registration in app succeeds
- [ ] Phone login in app succeeds

## Cost Estimation

**WhatsApp OTP**: Typically ₦2-5 per message
**SMS OTP**: Typically ₦5-10 per message

For 1,000 monthly active users:
- WhatsApp: ₦2,000 - ₦5,000/month
- SMS fallback: ₦500 - ₦1,000/month
- **Total**: ₦2,500 - ₦6,000/month

## SendChamp API Endpoints Used

### 1. WhatsApp Validation
```
POST /whatsapp/validate/phone_number
```
Validates if number has WhatsApp (required for auto mode)

### 2. Send OTP
```
POST /verification/create
```
Sends 6-digit OTP via specified channel

### 3. Verify OTP
```
POST /verification/confirm
```
Verifies OTP code entered by user

## References

- [SendChamp Dashboard](https://app.sendchamp.com)
- [SendChamp API Docs](https://sendchamp.readme.io)
- [SendChamp WhatsApp Validation](https://sendchamp.readme.io/reference/whatsapp-number-validation)
- [SendChamp OTP API](https://sendchamp.readme.io/reference/send-otp-api)
- [SendChamp Verify OTP](https://sendchamp.readme.io/reference/confirm-otp-api)

## Support

- SendChamp Support: support@sendchamp.com
- Documentation: https://sendchamp.readme.io
- Status Page: https://status.sendchamp.com
