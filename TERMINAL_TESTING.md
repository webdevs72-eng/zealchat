# Testing Cloud Functions from Terminal

## Setup (One-time)

The emulator is now configured. Just start it when needed.

## Usage

### Step 1: Start the Emulator (in one terminal)

```powershell
firebase emulators:start --only functions
```

Wait for: `✔ All emulators ready!`

### Step 2: Test Functions (in another terminal)

Load the test helper:
```powershell
. .\test-functions.ps1
```

Then run tests:

#### Test fetchDataPlans
```powershell
Test-FetchDataPlans -Network 'mtn'
Test-FetchDataPlans -Network 'airtel'
Test-FetchDataPlans -Network 'glo'
```

#### Test purchaseData
```powershell
Test-PurchaseData -Phone '08012345678' -PlanId 'PSPLAN_180' -Network 'mtn'
```

#### Test purchaseAirtime
```powershell
Test-PurchaseAirtime -Phone '08012345678' -Amount 100 -Network 'mtn'
```

### Direct Terminal Commands (No Helper)

#### fetchDataPlans
```powershell
$body = @{data=@{network='mtn'}} | ConvertTo-Json
Invoke-RestMethod -Uri 'http://127.0.0.1:5001/flutterpay-b3e07/us-central1/fetchDataPlans' -Method POST -ContentType 'application/json' -Body $body | ConvertTo-Json -Depth 10
```

#### purchaseData
```powershell
$body = @{data=@{phone='08012345678';planId='PSPLAN_180';network='mtn'}} | ConvertTo-Json
Invoke-RestMethod -Uri 'http://127.0.0.1:5001/flutterpay-b3e07/us-central1/purchaseData' -Method POST -ContentType 'application/json' -Body $body | ConvertTo-Json -Depth 10
```

#### purchaseAirtime
```powershell
$body = @{data=@{phone='08012345678';amount=100;network='mtn'}} | ConvertTo-Json
Invoke-RestMethod -Uri 'http://127.0.0.1:5001/flutterpay-b3e07/us-central1/purchaseAirtime' -Method POST -ContentType 'application/json' -Body $body | ConvertTo-Json -Depth 10
```

## Benefits

✅ **No app needed** - Test functions directly
✅ **Fast feedback** - See results instantly  
✅ **Real API calls** - Functions call actual Payscribe API
✅ **See all logs** - Function logs appear in emulator terminal
✅ **No deployment** - Test changes immediately after rebuilding

## Workflow

1. **Make changes** to functions code
2. **Stop emulator** (Ctrl+C)
3. **Restart emulator** (`firebase emulators:start --only functions`)
4. **Test from terminal** using commands above
5. **Deploy when ready** (`firebase deploy --only functions:FUNCTION_NAME`)

## Emulator UI

View all functions and logs in browser:
http://127.0.0.1:4000/functions

## Stop Emulator

Press `Ctrl+C` in the terminal running the emulator.
