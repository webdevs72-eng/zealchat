#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Initialize StroWallet Admin Settings in Firestore
.DESCRIPTION
    Creates admin_settings/strowallet_config and admin_settings/bill_payment_settings
    in Firestore for the bill payment system
.EXAMPLE
    .\INITIALIZE_STROWALLET_SETTINGS.ps1
#>

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Initialize StroWallet Admin Settings" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "This script will create admin settings for the StroWallet bill payment system." -ForegroundColor Yellow
Write-Host ""

# ============================================================================
# STEP 1: Prompt for StroWallet Credentials
# ============================================================================

Write-Host "Enter StroWallet API Credentials:" -ForegroundColor Cyan
Write-Host ""

$publicKey = Read-Host "StroWallet Public Key (required)"

while ([string]::IsNullOrWhiteSpace($publicKey)) {
    Write-Host "Public Key is required!" -ForegroundColor Red
    $publicKey = Read-Host "StroWallet Public Key (required)"
}

Write-Host ""
$environment = Read-Host "Environment [sandbox/production] (default: sandbox)"
if ([string]::IsNullOrWhiteSpace($environment)) {
    $environment = "sandbox"
}

Write-Host ""
$webhookSecret = Read-Host "Webhook Secret (optional, press Enter to skip)"

Write-Host ""
$defaultBank = Read-Host "Default Bank [nomba/paga/sterling/fidelity] (default: nomba)"
if ([string]::IsNullOrWhiteSpace($defaultBank)) {
    $defaultBank = "nomba"
}

# ============================================================================
# STEP 2: Bill Payment Settings
# ============================================================================

Write-Host ""
Write-Host "Bill Payment System Settings:" -ForegroundColor Cyan
Write-Host ""

$billPaymentEnabled = Read-Host "Enable Bill Payment System? [yes/no] (default: yes)"
if ([string]::IsNullOrWhiteSpace($billPaymentEnabled) -or $billPaymentEnabled -eq "yes") {
    $billPaymentEnabled = $true
} else {
    $billPaymentEnabled = $false
}

$maintenanceMode = Read-Host "Start in Maintenance Mode? [yes/no] (default: no)"
if ($maintenanceMode -eq "yes") {
    $maintenanceMode = $true
} else {
    $maintenanceMode = $false
}

Write-Host ""
Write-Host "Transaction Limits:" -ForegroundColor Cyan
$minBalance = Read-Host "Minimum Wallet Balance (default: 100)"
if ([string]::IsNullOrWhiteSpace($minBalance)) {
    $minBalance = 100
} else {
    $minBalance = [int]$minBalance
}

$maxTransaction = Read-Host "Maximum Transaction Amount (default: 100000)"
if ([string]::IsNullOrWhiteSpace($maxTransaction)) {
    $maxTransaction = 100000
} else {
    $maxTransaction = [int]$maxTransaction
}

Write-Host ""
Write-Host "Profit Configuration:" -ForegroundColor Cyan
$defaultProfitPercentage = Read-Host "Default Profit Percentage (default: 5)"
if ([string]::IsNullOrWhiteSpace($defaultProfitPercentage)) {
    $defaultProfitPercentage = 5
} else {
    $defaultProfitPercentage = [int]$defaultProfitPercentage
}

$defaultProfitAmount = Read-Host "Default Fixed Profit Amount (default: 10)"
if ([string]::IsNullOrWhiteSpace($defaultProfitAmount)) {
    $defaultProfitAmount = 10
} else {
    $defaultProfitAmount = [int]$defaultProfitAmount
}

$profitMode = Read-Host "Profit Mode [percentage/fixed/hybrid] (default: percentage)"
if ([string]::IsNullOrWhiteSpace($profitMode)) {
    $profitMode = "percentage"
}

Write-Host ""
Write-Host "Rate Limits:" -ForegroundColor Cyan
$txnsPerMinute = Read-Host "Transactions per Minute (default: 5)"
if ([string]::IsNullOrWhiteSpace($txnsPerMinute)) {
    $txnsPerMinute = 5
} else {
    $txnsPerMinute = [int]$txnsPerMinute
}

$txnsPerHour = Read-Host "Transactions per Hour (default: 50)"
if ([string]::IsNullOrWhiteSpace($txnsPerHour)) {
    $txnsPerHour = 50
} else {
    $txnsPerHour = [int]$txnsPerHour
}

$maxConcurrent = Read-Host "Max Concurrent Transactions (default: 3)"
if ([string]::IsNullOrWhiteSpace($maxConcurrent)) {
    $maxConcurrent = 3
} else {
    $maxConcurrent = [int]$maxConcurrent
}

# ============================================================================
# STEP 3: Create JSON Data
# ============================================================================

Write-Host ""
Write-Host "Creating Firestore import data..." -ForegroundColor Yellow

$timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")

$firestoreData = @{
    admin_settings = @{
        strowallet_config = @{
            public_key = $publicKey
            environment = $environment
            default_bank = $defaultBank
            last_updated = @{
                _seconds = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())
                _nanoseconds = 0
            }
            updated_by = "system_init"
        }
        bill_payment_settings = @{
            bill_payment_enabled = $billPaymentEnabled
            maintenance_mode = $maintenanceMode
            minimum_wallet_balance = $minBalance
            maximum_transaction_amount = $maxTransaction
            default_profit_percentage = $defaultProfitPercentage
            default_profit_amount = $defaultProfitAmount
            profit_mode = $profitMode
            transactions_per_minute = $txnsPerMinute
            transactions_per_hour = $txnsPerHour
            max_concurrent_transactions = $maxConcurrent
            last_updated = @{
                _seconds = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())
                _nanoseconds = 0
            }
            updated_by = "system_init"
        }
    }
}

# Add webhook_secret if provided
if (-not [string]::IsNullOrWhiteSpace($webhookSecret)) {
    $firestoreData.admin_settings.strowallet_config.webhook_secret = $webhookSecret
}

$jsonData = $firestoreData | ConvertTo-Json -Depth 10

$jsonData | Out-File -FilePath "strowallet_admin_settings.json" -Encoding UTF8

Write-Host "✅ Created: strowallet_admin_settings.json" -ForegroundColor Green
Write-Host ""

# ============================================================================
# STEP 4: Create Firebase Import Script
# ============================================================================

Write-Host "Creating Firebase import script..." -ForegroundColor Yellow

$firebaseImportScript = @'
const admin = require('firebase-admin');
const fs = require('fs');

// Initialize Firebase Admin
// Make sure GOOGLE_APPLICATION_CREDENTIALS is set or use service account
admin.initializeApp();

const db = admin.firestore();

async function importSettings() {
  try {
    console.log('Reading settings from strowallet_admin_settings.json...');
    
    const data = JSON.parse(fs.readFileSync('strowallet_admin_settings.json', 'utf8'));
    
    // Convert timestamp format
    const processTimestamp = (obj) => {
      if (obj.last_updated && obj.last_updated._seconds) {
        obj.last_updated = admin.firestore.Timestamp.fromMillis(obj.last_updated._seconds * 1000);
      }
      return obj;
    };
    
    const strowalletConfig = processTimestamp(data.admin_settings.strowallet_config);
    const billPaymentSettings = processTimestamp(data.admin_settings.bill_payment_settings);
    
    console.log('\nImporting strowallet_config...');
    await db.collection('admin_settings').doc('strowallet_config').set(strowalletConfig);
    console.log('✅ strowallet_config imported');
    
    console.log('\nImporting bill_payment_settings...');
    await db.collection('admin_settings').doc('bill_payment_settings').set(billPaymentSettings);
    console.log('✅ bill_payment_settings imported');
    
    console.log('\n🎉 Admin settings initialized successfully!');
    console.log('\nNext steps:');
    console.log('1. Deploy Cloud Functions: npm run deploy');
    console.log('2. Test virtual account creation');
    console.log('3. Configure webhook URL in StroWallet dashboard');
    
    process.exit(0);
  } catch (error) {
    console.error('❌ Error:', error.message);
    process.exit(1);
  }
}

importSettings();
'@

New-Item -Path "scripts" -ItemType Directory -Force | Out-Null
$firebaseImportScript | Out-File -FilePath "scripts\import_strowallet_settings.js" -Encoding UTF8

Write-Host "✅ Created: scripts/import_strowallet_settings.js" -ForegroundColor Green
Write-Host ""

# ============================================================================
# STEP 5: Display Instructions
# ============================================================================

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Import Options" -ForegroundColor Cyan
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

Write-Host "Option 1: Use Node.js Script (Recommended)" -ForegroundColor Yellow
Write-Host "  Prerequisites:" -ForegroundColor Gray
Write-Host "    - Firebase Admin SDK: npm install firebase-admin" -ForegroundColor Gray
Write-Host "    - Service account credentials configured" -ForegroundColor Gray
Write-Host ""
Write-Host "  Run:" -ForegroundColor Gray
Write-Host "    node scripts\import_strowallet_settings.js" -ForegroundColor White
Write-Host ""

Write-Host "Option 2: Firebase Console (Manual)" -ForegroundColor Yellow
Write-Host "  1. Go to: https://console.firebase.google.com" -ForegroundColor Gray
Write-Host "  2. Select your project" -ForegroundColor Gray
Write-Host "  3. Navigate to: Firestore Database" -ForegroundColor Gray
Write-Host "  4. Create collection: 'admin_settings'" -ForegroundColor Gray
Write-Host "  5. Create documents:" -ForegroundColor Gray
Write-Host "     - Document ID: strowallet_config" -ForegroundColor Gray
Write-Host "     - Document ID: bill_payment_settings" -ForegroundColor Gray
Write-Host "  6. Copy data from: strowallet_admin_settings.json" -ForegroundColor Gray
Write-Host ""

Write-Host "Option 3: Firebase CLI" -ForegroundColor Yellow
Write-Host "  firebase firestore:import strowallet_admin_settings.json" -ForegroundColor White
Write-Host ""

Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host "   Configuration Summary" -ForegroundColor Green
Write-Host "════════════════════════════════════════════════════════════════" -ForegroundColor Green
Write-Host "  Environment:        $environment" -ForegroundColor Gray
Write-Host "  Default Bank:       $defaultBank" -ForegroundColor Gray
Write-Host "  System Enabled:     $billPaymentEnabled" -ForegroundColor Gray
Write-Host "  Maintenance Mode:   $maintenanceMode" -ForegroundColor Gray
Write-Host "  Min Balance:        ₦$minBalance" -ForegroundColor Gray
Write-Host "  Max Transaction:    ₦$maxTransaction" -ForegroundColor Gray
Write-Host "  Profit Mode:        $profitMode" -ForegroundColor Gray
Write-Host "  Profit Percentage:  $defaultProfitPercentage%" -ForegroundColor Gray
Write-Host "  Profit Fixed:       ₦$defaultProfitAmount" -ForegroundColor Gray
Write-Host "  Rate Limit:         $txnsPerMinute/min, $txnsPerHour/hour" -ForegroundColor Gray
Write-Host ""

Write-Host "Files created:" -ForegroundColor Cyan
Write-Host "  ✓ strowallet_admin_settings.json" -ForegroundColor Green
Write-Host "  ✓ scripts/import_strowallet_settings.js" -ForegroundColor Green
Write-Host ""

Write-Host "⚠️  IMPORTANT: Keep your API keys secure!" -ForegroundColor Yellow
Write-Host "   - Do NOT commit strowallet_admin_settings.json to version control" -ForegroundColor Yellow
Write-Host "   - Add to .gitignore if not already included" -ForegroundColor Yellow
Write-Host ""
