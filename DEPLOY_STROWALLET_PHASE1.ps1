#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Deploy StroWallet Bill Payment System - Phase 1
.DESCRIPTION
    Deploys Cloud Functions, Firestore rules, and RTDB rules for Phase 1
    Phase 1 includes: Virtual Accounts, Wallet Management, Deposit Webhooks
.EXAMPLE
    .\DEPLOY_STROWALLET_PHASE1.ps1
#>

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Deploy StroWallet Bill Payment System - Phase 1" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "Phase 1 Components:" -ForegroundColor Yellow
Write-Host "  • Cloud Functions (createVirtualAccount, stroWalletWebhook, getWalletBalance)" -ForegroundColor Gray
Write-Host "  • Firestore Security Rules" -ForegroundColor Gray
Write-Host "  • Realtime Database Security Rules" -ForegroundColor Gray
Write-Host ""

# ============================================================================
# STEP 1: Pre-deployment Checks
# ============================================================================

Write-Host "Running pre-deployment checks..." -ForegroundColor Yellow
Write-Host ""

# Check if Firebase CLI is installed
Write-Host "  [1/5] Checking Firebase CLI..." -NoNewline
try {
    $firebaseVersion = firebase --version 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host " ✓" -ForegroundColor Green
    } else {
        throw
    }
} catch {
    Write-Host " ✗" -ForegroundColor Red
    Write-Host ""
    Write-Host "Firebase CLI not found!" -ForegroundColor Red
    Write-Host "Install: npm install -g firebase-tools" -ForegroundColor Yellow
    exit 1
}

# Check if logged into Firebase
Write-Host "  [2/5] Checking Firebase login..." -NoNewline
try {
    $firebaseUser = firebase projects:list --json 2>$null | ConvertFrom-Json
    if ($firebaseUser) {
        Write-Host " ✓" -ForegroundColor Green
    } else {
        throw
    }
} catch {
    Write-Host " ✗" -ForegroundColor Red
    Write-Host ""
    Write-Host "Not logged into Firebase!" -ForegroundColor Red
    Write-Host "Run: firebase login" -ForegroundColor Yellow
    exit 1
}

# Check if functions directory exists
Write-Host "  [3/5] Checking functions directory..." -NoNewline
if (Test-Path "functions") {
    Write-Host " ✓" -ForegroundColor Green
} else {
    Write-Host " ✗" -ForegroundColor Red
    Write-Host ""
    Write-Host "functions/ directory not found!" -ForegroundColor Red
    exit 1
}

# Check if TypeScript compiled successfully
Write-Host "  [4/5] Compiling TypeScript..." -NoNewline
Push-Location functions
try {
    npm run build 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host " ✓" -ForegroundColor Green
    } else {
        throw
    }
} catch {
    Write-Host " ✗" -ForegroundColor Red
    Write-Host ""
    Write-Host "TypeScript compilation failed!" -ForegroundColor Red
    Write-Host "Run: cd functions && npm run build" -ForegroundColor Yellow
    Pop-Location
    exit 1
} finally {
    Pop-Location
}

# Check if admin settings initialized
Write-Host "  [5/5] Checking admin settings..." -NoNewline
if (Test-Path "strowallet_admin_settings.json") {
    Write-Host " ✓" -ForegroundColor Green
} else {
    Write-Host " ⚠" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Warning: Admin settings not initialized!" -ForegroundColor Yellow
    Write-Host "Run: .\INITIALIZE_STROWALLET_SETTINGS.ps1 before deploying" -ForegroundColor Yellow
    Write-Host ""
    $continue = Read-Host "Continue anyway? [yes/no] (default: no)"
    if ($continue -ne "yes") {
        Write-Host "Deployment cancelled." -ForegroundColor Red
        exit 1
    }
}

Write-Host ""

# ============================================================================
# STEP 2: Confirmation
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Deployment Plan" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "The following will be deployed:" -ForegroundColor Yellow
Write-Host ""
Write-Host "Cloud Functions:" -ForegroundColor Cyan
Write-Host "  • createVirtualAccount (Callable)" -ForegroundColor Gray
Write-Host "  • stroWalletWebhook (HTTP)" -ForegroundColor Gray
Write-Host "  • getWalletBalance (Callable)" -ForegroundColor Gray
Write-Host ""
Write-Host "Firestore Collections (Security Rules):" -ForegroundColor Cyan
Write-Host "  • wallets" -ForegroundColor Gray
Write-Host "  • virtual_accounts" -ForegroundColor Gray
Write-Host "  • wallet_transactions" -ForegroundColor Gray
Write-Host "  • bill_payment_transactions" -ForegroundColor Gray
Write-Host "  • admin_activity_logs" -ForegroundColor Gray
Write-Host ""
Write-Host "Realtime Database Paths (Security Rules):" -ForegroundColor Cyan
Write-Host "  • wallet_balance_updates" -ForegroundColor Gray
Write-Host "  • deposit_notifications" -ForegroundColor Gray
Write-Host "  • bill_transaction_status" -ForegroundColor Gray
Write-Host "  • bill_payment_processing" -ForegroundColor Gray
Write-Host ""

$confirm = Read-Host "Continue with deployment? [yes/no] (default: no)"
if ($confirm -ne "yes") {
    Write-Host ""
    Write-Host "Deployment cancelled." -ForegroundColor Yellow
    exit 0
}

Write-Host ""

# ============================================================================
# STEP 3: Deploy Firestore Rules
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Deploying Firestore Rules" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "Deploying firestore.rules..." -ForegroundColor Yellow

try {
    firebase deploy --only firestore:rules 2>&1 | ForEach-Object {
        Write-Host $_ -ForegroundColor Gray
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Firestore rules deployed successfully!" -ForegroundColor Green
    } else {
        throw "Deployment failed"
    }
} catch {
    Write-Host ""
    Write-Host "❌ Failed to deploy Firestore rules!" -ForegroundColor Red
    Write-Host "Check the error above and try again." -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# ============================================================================
# STEP 4: Deploy Realtime Database Rules
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Deploying Realtime Database Rules" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "Deploying database.rules.json..." -ForegroundColor Yellow

try {
    firebase deploy --only database 2>&1 | ForEach-Object {
        Write-Host $_ -ForegroundColor Gray
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Realtime Database rules deployed successfully!" -ForegroundColor Green
    } else {
        throw "Deployment failed"
    }
} catch {
    Write-Host ""
    Write-Host "❌ Failed to deploy RTDB rules!" -ForegroundColor Red
    Write-Host "Check the error above and try again." -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# ============================================================================
# STEP 5: Deploy Cloud Functions
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Deploying Cloud Functions" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "Deploying Cloud Functions (this may take a few minutes)..." -ForegroundColor Yellow
Write-Host ""

try {
    firebase deploy --only functions:createVirtualAccount,functions:stroWalletWebhook,functions:getWalletBalance 2>&1 | ForEach-Object {
        Write-Host $_ -ForegroundColor Gray
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Cloud Functions deployed successfully!" -ForegroundColor Green
    } else {
        throw "Deployment failed"
    }
} catch {
    Write-Host ""
    Write-Host "❌ Failed to deploy Cloud Functions!" -ForegroundColor Red
    Write-Host "Check the error above and try again." -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# ============================================================================
# STEP 6: Get Webhook URL
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Deployment Summary" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "Retrieving webhook URL..." -ForegroundColor Yellow

try {
    $functionsInfo = firebase functions:list --json 2>$null | ConvertFrom-Json
    $webhookFunction = $functionsInfo | Where-Object { $_.name -like "*stroWalletWebhook" }
    
    if ($webhookFunction) {
        $webhookUrl = $webhookFunction.httpsTrigger.url
        Write-Host ""
        Write-Host "✅ Webhook URL:" -ForegroundColor Green
        Write-Host "   $webhookUrl" -ForegroundColor White
        Write-Host ""
        
        # Copy to clipboard if available
        try {
            $webhookUrl | Set-Clipboard
            Write-Host "   (URL copied to clipboard)" -ForegroundColor Gray
        } catch {
            # Clipboard not available, ignore
        }
    } else {
        Write-Host ""
        Write-Host "⚠️  Could not retrieve webhook URL automatically." -ForegroundColor Yellow
        Write-Host "   Check Firebase Console: Functions > stroWalletWebhook" -ForegroundColor Gray
    }
} catch {
    Write-Host ""
    Write-Host "⚠️  Could not retrieve webhook URL." -ForegroundColor Yellow
    Write-Host "   Check Firebase Console: Functions > stroWalletWebhook" -ForegroundColor Gray
}

Write-Host ""

# ============================================================================
# STEP 7: Post-deployment Instructions
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host "   🎉 Phase 1 Deployment Complete!" -ForegroundColor Green
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host ""

Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host ""

Write-Host "1. Initialize Admin Settings (if not done):" -ForegroundColor Yellow
Write-Host "   .\INITIALIZE_STROWALLET_SETTINGS.ps1" -ForegroundColor White
Write-Host "   node scripts\import_strowallet_settings.js" -ForegroundColor White
Write-Host ""

Write-Host "2. Configure StroWallet Webhook:" -ForegroundColor Yellow
Write-Host "   • Log into StroWallet dashboard" -ForegroundColor Gray
Write-Host "   • Go to: Developer > Webhooks or Settings" -ForegroundColor Gray
Write-Host "   • Set webhook URL to:" -ForegroundColor Gray
if ($webhookUrl) {
    Write-Host "     $webhookUrl" -ForegroundColor White
} else {
    Write-Host "     (Get from Firebase Console > Functions > stroWalletWebhook)" -ForegroundColor White
}
Write-Host ""

Write-Host "3. Test Virtual Account Creation:" -ForegroundColor Yellow
Write-Host "   • From your Flutter app, call createVirtualAccount()" -ForegroundColor Gray
Write-Host "   • Check Firestore: virtual_accounts collection" -ForegroundColor Gray
Write-Host "   • Verify account number created" -ForegroundColor Gray
Write-Host ""

Write-Host "4. Test Deposit Flow:" -ForegroundColor Yellow
Write-Host "   • Transfer money to virtual account (sandbox)" -ForegroundColor Gray
Write-Host "   • Check webhook logs: firebase functions:log --only stroWalletWebhook" -ForegroundColor Gray
Write-Host "   • Verify wallet credited in Firestore: wallets collection" -ForegroundColor Gray
Write-Host "   • Check RTDB for real-time updates" -ForegroundColor Gray
Write-Host ""

Write-Host "5. Monitor Cloud Functions:" -ForegroundColor Yellow
Write-Host "   firebase functions:log" -ForegroundColor White
Write-Host "   firebase functions:log --only createVirtualAccount" -ForegroundColor White
Write-Host "   firebase functions:log --only stroWalletWebhook" -ForegroundColor White
Write-Host ""

Write-Host "Useful Commands:" -ForegroundColor Cyan
Write-Host "  • View functions:      firebase functions:list" -ForegroundColor Gray
Write-Host "  • View logs:           firebase functions:log" -ForegroundColor Gray
Write-Host "  • Delete function:     firebase functions:delete FUNCTION_NAME" -ForegroundColor Gray
Write-Host "  • Redeploy:            firebase deploy --only functions" -ForegroundColor Gray
Write-Host ""

Write-Host "Documentation:" -ForegroundColor Cyan
Write-Host "  • Setup Guide:         STROWALLET_SETUP_GUIDE.md" -ForegroundColor Gray
Write-Host "  • API Reference:       STROWALLET_BILL_PAYMENT_SYSTEM.md" -ForegroundColor Gray
Write-Host ""

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host ""
