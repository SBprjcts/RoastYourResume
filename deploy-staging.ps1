# Deploy Resume Roaster - Staging Environment
# This script automates the deployment of the staging stack

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Resume Roaster - Staging Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Set error action preference
$ErrorActionPreference = "Stop"

# Check if SAM CLI is installed
try {
    $samVersion = sam --version
    Write-Host "✓ SAM CLI found: $samVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ SAM CLI not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install SAM CLI from:" -ForegroundColor Yellow
    Write-Host "https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html" -ForegroundColor Yellow
    exit 1
}

# Check if AWS CLI is installed
try {
    $awsVersion = aws --version
    Write-Host "✓ AWS CLI found: $awsVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ AWS CLI not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install AWS CLI from:" -ForegroundColor Yellow
    Write-Host "https://aws.amazon.com/cli/" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Navigate to backend directory
$backendDir = Join-Path $PSScriptRoot "backend"
if (-Not (Test-Path $backendDir)) {
    Write-Host "✗ Backend directory not found at: $backendDir" -ForegroundColor Red
    exit 1
}

Set-Location $backendDir
Write-Host "Working directory: $backendDir" -ForegroundColor Gray
Write-Host ""

# Step 1: Build the SAM application
Write-Host "[Step 1/4] Building SAM application..." -ForegroundColor Cyan
try {
    sam build
    Write-Host "✓ Build completed successfully" -ForegroundColor Green
    Write-Host ""
} catch {
    Write-Host "✗ Build failed!" -ForegroundColor Red
    Write-Host $_.Exception.Message
    exit 1
}

# Step 2: Deploy to staging
Write-Host "[Step 2/4] Deploying to staging environment..." -ForegroundColor Cyan
Write-Host "This may take 5-10 minutes on first deployment..." -ForegroundColor Yellow
Write-Host ""

try {
    # Check if this is first deployment (guided) or subsequent
    $stackExists = $false
    try {
        aws cloudformation describe-stacks --stack-name resume-roaster-backend-staging --region us-east-1 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $stackExists = $true
        }
    } catch {
        $stackExists = $false
    }

    if ($stackExists) {
        # Stack exists, do normal deployment
        Write-Host "Updating existing staging stack..." -ForegroundColor Yellow
        sam deploy --config-env staging
    } else {
        # First deployment, use guided mode
        Write-Host "First-time deployment detected. Using guided mode..." -ForegroundColor Yellow
        Write-Host ""
        Write-Host "When prompted:" -ForegroundColor Cyan
        Write-Host "  - Stack Name: resume-roaster-backend-staging (already configured)" -ForegroundColor Gray
        Write-Host "  - AWS Region: us-east-1 (already configured)" -ForegroundColor Gray
        Write-Host "  - Parameter Environment: staging (already configured)" -ForegroundColor Gray
        Write-Host "  - Confirm changes before deploy: Y" -ForegroundColor Gray
        Write-Host "  - Allow SAM CLI IAM role creation: Y" -ForegroundColor Gray
        Write-Host "  - Save arguments to configuration file: Y" -ForegroundColor Gray
        Write-Host ""

        sam deploy --config-env staging --guided
    }

    Write-Host "✓ Deployment completed successfully" -ForegroundColor Green
    Write-Host ""
} catch {
    Write-Host "✗ Deployment failed!" -ForegroundColor Red
    Write-Host $_.Exception.Message
    exit 1
}

# Step 3: Capture stack outputs
Write-Host "[Step 3/4] Capturing stack outputs..." -ForegroundColor Cyan
try {
    $outputsFile = Join-Path $PSScriptRoot "staging-outputs.json"
    aws cloudformation describe-stacks `
        --stack-name resume-roaster-backend-staging `
        --region us-east-1 `
        --query 'Stacks[0].Outputs' > $outputsFile

    Write-Host "✓ Outputs saved to: staging-outputs.json" -ForegroundColor Green

    # Parse and display key outputs
    $outputs = Get-Content $outputsFile | ConvertFrom-Json
    Write-Host ""
    Write-Host "Key Outputs:" -ForegroundColor Cyan
    foreach ($output in $outputs) {
        Write-Host "  $($output.OutputKey): $($output.OutputValue)" -ForegroundColor Gray
    }
    Write-Host ""
} catch {
    Write-Host "✗ Failed to capture outputs" -ForegroundColor Red
    Write-Host $_.Exception.Message
}

# Step 4: Get API Key
Write-Host "[Step 4/4] Retrieving API Gateway key..." -ForegroundColor Cyan
try {
    $apiKeyRaw = aws apigateway get-api-keys --region us-east-1 --include-values --query `"items[?name=='ResumeRoasterApi-staging-ApiKey'].value`" --output text
    $apiKey = ($apiKeyRaw -split "`n")[0].Trim()

    if ($apiKey) {
        Write-Host "✓ API Key retrieved" -ForegroundColor Green
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host " Staging Deployment Complete!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Next Steps:" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "1. Update frontend/.env.staging with these values:" -ForegroundColor White
        Write-Host ""

        # Extract API Gateway URL from outputs
        $apiUrl = ($outputs | Where-Object { $_.OutputKey -eq "ApiGatewayInvokeUrl" }).OutputValue
        if ($apiUrl) {
            $cleanUrl = $apiUrl -replace '/roast$', ''
            Write-Host "   LAMBDA_API_GATEWAY_URL=$cleanUrl" -ForegroundColor Gray
        }
        Write-Host "   API_GATEWAY_KEY=$apiKey" -ForegroundColor Gray
        Write-Host "   S3_BUCKET_NAME=resume-roaster-uploads-staging-827445769026" -ForegroundColor Gray
        Write-Host ""

        Write-Host "2. Copy .env.staging to .env.local for local development:" -ForegroundColor White
        Write-Host "   cd frontend" -ForegroundColor Gray
        Write-Host "   copy .env.staging .env.local" -ForegroundColor Gray
        Write-Host ""

        Write-Host "3. Test locally:" -ForegroundColor White
        Write-Host "   npm run dev" -ForegroundColor Gray
        Write-Host ""

        Write-Host "4. Verify staging environment:" -ForegroundColor White
        Write-Host "   - Upload a test PDF" -ForegroundColor Gray
        Write-Host "   - Check CloudWatch Logs: /aws/lambda/resume-roaster-staging" -ForegroundColor Gray
        Write-Host "   - Verify S3 staging bucket has the file" -ForegroundColor Gray
        Write-Host ""

    } else {
        Write-Host "⚠ API Key not found. You may need to retrieve it manually:" -ForegroundColor Yellow
        Write-Host "  aws apigateway get-api-keys --region us-east-1 --include-values" -ForegroundColor Gray
    }
} catch {
    Write-Host "✗ Failed to retrieve API key" -ForegroundColor Red
    Write-Host $_.Exception.Message
}

Write-Host "Full outputs saved to: $outputsFile" -ForegroundColor Cyan
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Deployment script completed!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
