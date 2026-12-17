# PowerShell script to remove cloud_functions imports from remaining files

$files = @(
    "lib\features\admin\screens\admin_frozen_orders_screen.dart",
    "lib\features\admin\screens\error_logging_settings_screen.dart",
    "lib\features\admin\screens\temp_errors_screen.dart",
    "lib\features\admin\widgets\transaction_review_modal.dart",
    "lib\features\bill_payments\repositories\bill_payment_repository.dart",
    "lib\features\bill_payments\repositories\bill_repository.dart",
    "lib\features\bill_payments\screens\bill_detail_screens.dart",
    "lib\features\bill_payments\services\bill_payment_service.dart",
    "lib\features\bill_payments\services\bill_payment_service_v2.dart",
    "lib\features\calls\services\jitsi_call_handler.dart",
    "lib\features\calls\services\livekit_call_service.dart"
)

foreach ($file in $files) {
    if (Test-Path $file) {
        Write-Host "Processing $file..." -ForegroundColor Cyan
        
        # Read content
        $content = Get-Content $file -Raw
        
        # Remove cloud_functions import
        $content = $content -replace "import 'package:cloud_functions/cloud_functions\.dart';\r?\n", ""
        
        # Add Railway API import if not present (after other imports)
        if ($content -notmatch "railway_api_service\.dart") {
            # Find last import statement
            if ($content -match "(import [^;]+;\r?\n)(?!import)") {
                $lastImport = $Matches[0]
                $content = $content -replace [regex]::Escape($lastImport), "$lastImport`nimport '../../../core/services/railway_api_service.dart';`n"
            }
        }
        
        # Replace FirebaseFunctions with RailwayApiService patterns
        $content = $content -replace "FirebaseFunctions\.instanceFor\([^\)]+\)\.httpsCallable\('([^']+)'\)", "RailwayApiService().call('`$1'"
        $content = $content -replace "FirebaseFunctions\.instance\.httpsCallable\('([^']+)'\)", "RailwayApiService().call('`$1'"
        $content = $content -replace "final callable = FirebaseFunctions[^;]+;", "final api = RailwayApiService();"
        $content = $content -replace "await callable\.call\(", "await api.call("
        $content = $content -replace "FirebaseFunctionsException", "RailwayApiException"
        $content = $content -replace "response\.data\[", "response["
        $content = $content -replace "result\.data\[", "result["
        
        # Write back
        Set-Content $file $content -NoNewline
        Write-Host "✓ Fixed $file" -ForegroundColor Green
    }
}

Write-Host "`nDone! Fixed $(($files | Where-Object { Test-Path $_ }).Count) files." -ForegroundColor Green
