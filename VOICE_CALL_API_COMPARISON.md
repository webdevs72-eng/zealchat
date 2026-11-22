# Voice Call API Comparison for Web & Android

## Requirements
- ✅ Web support
- ✅ Android support  
- ✅ Free tier / Monthly quota
- ✅ Voice calling (audio only, not video)

---

## Top Candidates Comparison

### 1. **Agora (RECOMMENDED)**

**Free Tier**: 10,000 minutes per month (FREE)
**Paid**: Beyond 10k minutes, pay-as-you-go (~$0.0099-0.015/min depending on region)

**Pros**:
- ✅ Generous free tier (10,000 min/month = ~166 hours)
- ✅ Web SDK: Yes (WebRTC-based)
- ✅ Android SDK: Yes (native)
- ✅ Low latency (<100ms)
- ✅ No minimum monthly fee for free tier users
- ✅ Global infrastructure
- ✅ Excellent documentation
- ✅ Recently updated pricing model (2025)

**Cons**:
- After free tier, can get expensive ($500+ minimum for paid accounts in some cases)
- More complex setup than WebRTC-only solutions

**Flutter Integration**: 
- `agora_rtc_engine` package available
- Supports both Android and Web

**Best For**: Production apps needing reliability with cost-effective free tier

---

### 2. **VideoSDK**

**Free Tier**: $20 credit one-time + 10,000 participant-minutes/month
**Paid**: $0.00199-0.0039/min depending on resolution

**Pros**:
- ✅ Free $20 credit for new accounts
- ✅ 10,000 free minutes monthly
- ✅ Web SDK: Yes (WebRTC)
- ✅ Android SDK: Yes
- ✅ Developer-friendly APIs
- ✅ Ranked #1 for WebRTC voice in 2026
- ✅ Fast integration (sub-second latency)

**Cons**:
- After free credit, needs payment method on file
- Participant-minutes billing (more complex for pricing prediction)

**Flutter Integration**:
- Official `videosdk` Flutter package
- Good examples and documentation

**Best For**: Startups and MVPs with quick time-to-market

---

### 3. **Telnyx (WebRTC-based)**

**Free Tier**: Free TURN servers + WebRTC
**Paid**: Custom pricing based on usage

**Pros**:
- ✅ WebRTC-native (no proprietary SDK dependency)
- ✅ Open source Flutter SDK available
- ✅ Web support: Yes
- ✅ Android support: Yes
- ✅ Flutter voice commons package (simplified integration)
- ✅ Excellent for peer-to-peer calling

**Cons**:
- Less mature free tier documentation
- Pricing model less clear
- Smaller community than Agora/VideoSDK

**Flutter Integration**:
- `telnyx_webrtc` + `flutter_voice_commons`
- Good GitHub documentation

**Best For**: P2P calling architectures

---

### 4. **Twilio**

**Free Tier**: $15 credit for trial (limited)
**Paid**: $0.0085/min outbound, $0.014/min inbound (PSTN calls)

**Pros**:
- ✅ Huge ecosystem (SMS, Video, etc.)
- ✅ Mature platform
- ✅ Web & Android support

**Cons**:
- ❌ Very limited free tier ($15 credit)
- ❌ PSTN-focused (phone numbers), not P2P calling
- ❌ Expensive for app-to-app voice ($0.0085/min minimum)
- ❌ Higher overhead for simple calling needs

**Not recommended** for app calling due to pricing and architecture mismatch

---

### 5. **Pure WebRTC (Open Source)**

Options: `flutter_webrtc` + custom signaling server

**Free Tier**: Free (self-hosted)
**Paid**: Only if you host signaling server (Firebase, etc.)

**Pros**:
- ✅ Completely free
- ✅ Full control
- ✅ Web & Android support
- ✅ Open source

**Cons**:
- ❌ Complex implementation (need TURN server, signaling)
- ❌ Need to handle server infrastructure
- ❌ More development overhead
- ❌ NAT traversal complexity
- ❌ Scaling challenges

**Best For**: Teams with infrastructure expertise, fully self-hosted preference

---

## **RECOMMENDATION**

### **Choose: AGORA** ✅

**Why Agora is best for ZealChat:**

1. **Generous Free Tier**: 10,000 minutes/month (666+ hours) = essentially free for most startups
2. **Both Web & Android**: Native SDKs and Flutter packages available
3. **No Surprises**: Free tier has no minimum fees or hidden costs
4. **Production Ready**: Used by thousands of apps, battle-tested
5. **Easy Integration**: `agora_rtc_engine` package handles Android/Web seamlessly
6. **Scalability**: Ready to scale without major rewrites
7. **Recent Updates**: 2025 pricing changes made it more developer-friendly
8. **Documentation**: Extensive docs and examples

### **Setup Path**:
1. Create Agora account → Get App ID
2. Add `agora_rtc_engine` to Flutter pubspec.yaml
3. Implement voice call UI + signaling (via Firebase Realtime DB)
4. Deploy → Get free 10,000 min/month

### **Cost Projection**:
- **Months 1-12**: FREE (10k min/mo = enough for 50-100 active users)
- **Month 13+** (if scaling): Only pay for usage beyond 10k min, ~$0.0099/min average

---

## Alternative Recommendation

If you prefer **more free credits + developer-friendly**: Choose **VideoSDK**
- Same 10,000 min/month free
- $20 additional credit
- Slightly simpler API
- Ranked #1 for developer experience in 2026

---

## Decision Matrix

| Factor | Agora | VideoSDK | Telnyx | Twilio | WebRTC |
|--------|-------|----------|--------|--------|--------|
| Free Tier | ⭐⭐⭐⭐⭐ 10k min | ⭐⭐⭐⭐⭐ 10k+$20 | ⭐⭐ TURN only | ⭐ $15 credit | ⭐⭐⭐⭐⭐ Free |
| Web Support | ✅ | ✅ | ✅ | ✅ | ✅ |
| Android Support | ✅ | ✅ | ✅ | ✅ | ✅ |
| Ease of Integration | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐ | ⭐ |
| Production Ready | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐ |
| Pricing After Free | Moderate | Low | Low | High | N/A |
| Community Size | Large | Medium | Small | Huge | Large |

---

## Next Steps

1. **Create Agora Account**: https://www.agora.io/en/
2. **Get App ID** from Agora Console
3. **Add to pubspec.yaml**: 
   ```yaml
   dependencies:
     agora_rtc_engine: ^6.0.0
   ```
4. **Design Spec**: Voice call feature requirements & architecture
5. **Implementation**: Call initiation → audio stream → call termination

Would you like me to create a spec for implementing voice calling with Agora?
