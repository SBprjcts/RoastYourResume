# Setup Frontend - Staging Environment Configuration
# Run this script AFTER deploying the staging backend

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Frontend Staging Configuration" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if staging-outputs.json exists
$outputsFile = Join-Path $PSScriptRoot "staging-outputs.json"
if (-Not (Test-Path $outputsFile)) {
    Write-Host "✗ staging-outputs.json not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please run deploy-staging.ps1 first to deploy the backend." -ForegroundColor Yellow
    exit 1
}

# Parse outputs
try {
    $outputs = Get-Content $outputsFile | ConvertFrom-Json
    $apiUrl = ($outputs | Where-Object { $_.OutputKey -eq "ApiGatewayInvokeUrl" }).OutputValue
    $apiGatewayUrl = $apiUrl -replace '/roast$', ''

    Write-Host "✓ Loaded staging outputs" -ForegroundColor Green
    Write-Host "  API Gateway URL: $apiGatewayUrl" -ForegroundColor Gray
    Write-Host ""
} catch {
    Write-Host "✗ Failed to parse staging-outputs.json" -ForegroundColor Red
    exit 1
}

# Get API Key
Write-Host "Retrieving API Gateway key..." -ForegroundColor Cyan
try {
    $apiKeyRaw = aws apigateway get-api-keys --region us-east-1 --include-values --query `"items[?name=='ResumeRoasterApi-staging-ApiKey'].value`" --output text
    $apiKey = ($apiKeyRaw -split "`n")[0].Trim()

    if (-Not $apiKey) {
        Write-Host "✗ API Key not found!" -ForegroundColor Red
        exit 1
    }

    Write-Host "✓ API Key retrieved" -ForegroundColor Green
    Write-Host ""
} catch {
    Write-Host "✗ Failed to retrieve API key" -ForegroundColor Red
    exit 1
}

# Create .env.staging file
$frontendDir = Join-Path $PSScriptRoot "frontend"
$envStagingFile = Join-Path $frontendDir ".env.staging"

Write-Host "Creating .env.staging file..." -ForegroundColor Cyan

    # Try to read AWS credentials from existing .env.local
    $envLocalFile = Join-Path $frontendDir ".env.local"
    $awsAccessKey = "YOUR_AWS_ACCESS_KEY_ID"
    $awsSecretKey = "YOUR_AWS_SECRET_ACCESS_KEY"

    if (Test-Path $envLocalFile) {
        Get-Content $envLocalFile | ForEach-Object {
            if ($_ -match '^AWS_ACCESS_KEY_ID=(.+)$') {
                $awsAccessKey = $Matches[1]
            }
            if ($_ -match '^AWS_SECRET_ACCESS_KEY=(.+)$') {
                $awsSecretKey = $Matches[1]
            }
        }
    }

$envContent = @"
# Staging Backend Configuration
NEXT_PUBLIC_ENVIRONMENT=staging

# AWS Configuration (same credentials as production)
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=$awsAccessKey
AWS_SECRET_ACCESS_KEY=$awsSecretKey

# S3 Bucket (Staging)
S3_BUCKET_NAME=resume-roaster-uploads-staging-827445769026

# Lambda API Gateway (Staging)
LAMBDA_API_GATEWAY_URL=$apiGatewayUrl
API_GATEWAY_KEY=$apiKey
"@

Set-Content -Path $envStagingFile -Value $envContent
Write-Host "✓ Created: $envStagingFile" -ForegroundColor Green
Write-Host ""

# Create .env.local for local development
$envLocalFile = Join-Path $frontendDir ".env.local"
Write-Host "Creating .env.local for local development..." -ForegroundColor Cyan
Copy-Item $envStagingFile $envLocalFile -Force
Write-Host "✓ Created: $envLocalFile (copy of .env.staging)" -ForegroundColor Green
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Frontend Configuration Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "📋 Next Steps:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Start the frontend development server:" -ForegroundColor White
Write-Host "   cd frontend" -ForegroundColor Gray
Write-Host "   npm run dev" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Test the staging environment:" -ForegroundColor White
Write-Host "   - Open http://localhost:3000" -ForegroundColor Gray
Write-Host "   - Upload a test PDF" -ForegroundColor Gray
Write-Host "   - Verify it processes successfully" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Check CloudWatch Logs:" -ForegroundColor White
Write-Host "   Log Group: /aws/lambda/resume-roaster-staging" -ForegroundColor Gray
Write-Host ""
Write-Host "4. Verify S3 Upload:" -ForegroundColor White
Write-Host "   aws s3 ls s3://resume-roaster-uploads-staging-827445769026/uploads/" -ForegroundColor Gray
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
