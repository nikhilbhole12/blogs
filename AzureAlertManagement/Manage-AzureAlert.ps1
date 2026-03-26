# Manage-AzureAlert.ps1
# Usage: .\Manage-AzureAlert.ps1 -Input "enable TX UAT"
#        .\Manage-AzureAlert.ps1 -Input "disable CA Prod"

param (
    [Parameter(Mandatory = $true)]
    [string]$Input
)

# ---------------------------------------------------------------------------
# Subscription map: keys are "<StateCode>-<Environment>" (case-insensitive)
# Replace the GUIDs below with your actual Azure subscription IDs.
# ---------------------------------------------------------------------------
$subscriptionMap = @{
    "TX-UAT"   = "00000000-0000-0000-0000-000000000001"
    "TX-PROD"  = "00000000-0000-0000-0000-000000000002"
    "CA-UAT"   = "00000000-0000-0000-0000-000000000003"
    "CA-PROD"  = "00000000-0000-0000-0000-000000000004"
    "NY-UAT"   = "00000000-0000-0000-0000-000000000005"
    "NY-PROD"  = "00000000-0000-0000-0000-000000000006"
    # Add additional state/environment combinations as needed
}

# ---------------------------------------------------------------------------
# Parse input
# ---------------------------------------------------------------------------
$words = $Input.Trim() -split '\s+'

if ($words.Count -ne 3) {
    Write-Error "Invalid input. Expected exactly three words: <enable|disable> <StateCode> <UAT|Prod>"
    exit 1
}

$action      = $words[0].ToLower()
$stateCode   = $words[1].ToUpper()
$environment = $words[2]

# Validate action
if ($action -notin @("enable", "disable")) {
    Write-Error "Invalid action '$action'. Must be 'enable' or 'disable'."
    exit 1
}

# Validate environment
if ($environment -notin @("UAT", "Prod", "uat", "prod")) {
    Write-Error "Invalid environment '$environment'. Must be 'UAT' or 'Prod'."
    exit 1
}

$environmentNormalised = if ($environment -ieq "prod") { "PROD" } else { "UAT" }
$mapKey = "$stateCode-$environmentNormalised"

if (-not $subscriptionMap.ContainsKey($mapKey)) {
    Write-Error "No subscription found for state '$stateCode' and environment '$environmentNormalised'. Add it to the subscriptionMap."
    exit 1
}

$subscriptionId = $subscriptionMap[$mapKey]

# ---------------------------------------------------------------------------
# Login to Azure
# ---------------------------------------------------------------------------
Write-Host "Logging in to Azure..."
Connect-AzAccount -ErrorAction Stop | Out-Null

# ---------------------------------------------------------------------------
# Set subscription context
# ---------------------------------------------------------------------------
Write-Host "Setting subscription context to '$mapKey' ($subscriptionId)..."
Set-AzContext -SubscriptionId $subscriptionId -ErrorAction Stop | Out-Null

# ---------------------------------------------------------------------------
# Retrieve all Azure Monitor alerts in the subscription
# ---------------------------------------------------------------------------
Write-Host "Retrieving alert rules for subscription '$subscriptionId'..."
$alerts = Get-AzMetricAlertRuleV2 -ErrorAction SilentlyContinue
$activityAlerts = Get-AzActivityLogAlert -ErrorAction SilentlyContinue

if ((-not $alerts) -and (-not $activityAlerts)) {
    Write-Warning "No alert rules found in subscription '$subscriptionId'."
    exit 0
}

$enabled = ($action -eq "enable")
$updatedCount = 0

# ---------------------------------------------------------------------------
# Update metric alert rules
# ---------------------------------------------------------------------------
foreach ($alert in $alerts) {
    $resourceGroup = $alert.Id -replace '/subscriptions/.*/resourceGroups/([^/]+)/.*', '$1'

    if ($enabled -and -not $alert.Enabled) {
        Update-AzMetricAlertRuleV2 `
            -Name $alert.Name `
            -ResourceGroupName $resourceGroup `
            -Enabled $true `
            -ErrorAction Stop | Out-Null
        $updatedCount++
        Write-Verbose "Metric alert '$($alert.Name)' enabled."
    }
    elseif (-not $enabled -and $alert.Enabled) {
        Update-AzMetricAlertRuleV2 `
            -Name $alert.Name `
            -ResourceGroupName $resourceGroup `
            -Enabled $false `
            -ErrorAction Stop | Out-Null
        $updatedCount++
        Write-Verbose "Metric alert '$($alert.Name)' disabled."
    }
}

# ---------------------------------------------------------------------------
# Update activity log alert rules
# ---------------------------------------------------------------------------
foreach ($alert in $activityAlerts) {
    $resourceGroup = $alert.Id -replace '/subscriptions/.*/resourceGroups/([^/]+)/.*', '$1'

    if ($enabled -and -not $alert.Enabled) {
        Update-AzActivityLogAlert `
            -Name $alert.Name `
            -ResourceGroupName $resourceGroup `
            -Enabled $true `
            -ErrorAction Stop | Out-Null
        $updatedCount++
        Write-Verbose "Activity log alert '$($alert.Name)' enabled."
    }
    elseif (-not $enabled -and $alert.Enabled) {
        Update-AzActivityLogAlert `
            -Name $alert.Name `
            -ResourceGroupName $resourceGroup `
            -Enabled $false `
            -ErrorAction Stop | Out-Null
        $updatedCount++
        Write-Verbose "Activity log alert '$($alert.Name)' disabled."
    }
}

# ---------------------------------------------------------------------------
# Success message
# ---------------------------------------------------------------------------
$actionPast = if ($enabled) { "enabled" } else { "disabled" }

if ($updatedCount -gt 0) {
    Write-Host ""
    Write-Host "SUCCESS: $updatedCount alert rule(s) $actionPast in $stateCode $environmentNormalised (Subscription: $subscriptionId)." -ForegroundColor Green
}
else {
    Write-Host ""
    Write-Host "SUCCESS: All alert rules in $stateCode $environmentNormalised were already $actionPast. No changes made." -ForegroundColor Yellow
}
