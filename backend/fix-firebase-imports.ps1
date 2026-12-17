# PowerShell script to replace all firebase-functions imports with mock

$files = Get-ChildItem -Path "src" -Recurse -Filter "*.ts"

$count = 0
foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw
    
    # Pattern 1: import * as functions from 'firebase-functions';
    if ($content -match "import \* as functions from 'firebase-functions';") {
        $newContent = $content -replace "import \* as functions from 'firebase-functions';", "import * as functions from '../firebase-functions-mock';"
        Set-Content -Path $file.FullName -Value $newContent -NoNewline
        Write-Host "Fixed (single quotes): $($file.Name)"
        $count++
    }
    # Pattern 2: import * as functions from "firebase-functions";
    elseif ($content -match 'import \* as functions from "firebase-functions";') {
        $newContent = $content -replace 'import \* as functions from "firebase-functions";', "import * as functions from '../firebase-functions-mock';"
        Set-Content -Path $file.FullName -Value $newContent -NoNewline
        Write-Host "Fixed (double quotes): $($file.Name)"
        $count++
    }
}

Write-Host "`nTotal files fixed: $count"
