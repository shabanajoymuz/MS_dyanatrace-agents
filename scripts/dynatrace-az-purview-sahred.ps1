$requiredEnvVars = @(
    'api_token',
    'dynatraceUrl',
    'ConnectionName',
    'AZURE_TENANT_ID',
    'clientId',
    'clientSecret'
)


foreach ($var in $requiredEnvVars) {
    if (-not (Test-Path "Env:$var")) {
        throw "Environment variable $var is not set."
    }
}

$activationData = @{}

$has_endpoint = "$Env:dynatraceUrl/platform/classic/environment-api/v2/settings/objects?validateOnly=false&adminAccess=false"
$randomString = -join ((65..90 + 97..122) | Get-Random -Count 8 | ForEach-Object { [char]$_ })

$jsonBody = @"
[
    {
        "value": {
            "clientSecret": {
                "directoryId": "$($Env:AZURE_TENANT_ID)",
                "applicationId": "$($Env:clientId)",
                "clientSecret": "$($Env:clientSecret)",
                "consumers": ["SVC:com.dynatrace.da"]
            },
            "name": "da_azure_connection_$randomString",
            "type": "clientSecret"
        },
        "schemaId": "builtin:hyperscaler-authentication.connections.azure"
    }
]
"@

Write-Output "Creating Credential for Dynatrace Azure Connection..."
try
{
    Write-Output "Req: POST $has_endpoint"
    $response = Invoke-WebRequest -SkipCertificateCheck `
        -ContentType "application/json" `
        -Method POST `
        -Uri $has_endpoint `
        -Headers @{
        "Accept" = "application/json"
        "Authorization" = "Bearer $Env:api_token"
    } `
        -Body ($jsonBody)

    if ($response.StatusCode -eq 200) {
        $jsonResponse = $response.Content | ConvertFrom-Json

        $activationData['connectionId'] = $jsonResponse[0].objectId
        Write-Output $activationData['connectionId']
    } else {
        throw "HAS Request failed with status code: $($response)"
    }
}
catch {
    throw "HAS Request failed with status code: $($_.ErrorDetails.Message)"
}
Write-Output "Done creating Credential for Dynatrace Azure Connection."

$extensionName = "com.dynatrace.extension.da-azure"
$extensionVersion = "0.1.6"
$extensions_endpoint = "$Env:dynatraceUrl/platform/extensions/v1/$extensionName/monitoring-configuration"

$configurationObject = @"
[{
    "scope": "integration-azure",
    "value": {
        "enabled": true,
        "description": "$Env:ConnectionName",
        "version": "$extensionVersion",
        "featureSets": [
            "microsoft_apimanagement.service_essential",
            "microsoft_cache.redis_essential",
            "microsoft_devices.iothubs_essential",
            "microsoft_documentdb.databaseaccounts_essential",
            "microsoft_network.applicationgateways_essential",
            "microsoft_network.loadbalancers_essential",
            "microsoft_sql.servers.databases_essential",
            "microsoft_storage.storageaccounts_essential",
            "microsoft_storage.storageaccounts.blobservices_essential",
            "microsoft_storage.storageaccounts.fileservices_essential",
            "microsoft_storage.storageaccounts.queueservices_essential",
            "microsoft_storage.storageaccounts.tableservices_essential",
            "microsoft_compute.virtualmachines_essential",
            "microsoft_compute.virtualmachinescalesets_essential",
            "microsoft_eventhub.namespaces_essential",
            "microsoft_servicebus.namespaces_essential",
            "microsoft_web.sites_app_essential",
            "microsoft_web.sites_functionapp_essential",
            "microsoft_web.sites_functionapp_workflowapp_essential",
            "microsoft_logic.workflows_essential",
            "microsoft_app.containerapps_essential",
            "microsoft_cognitiveservices.accounts_essential"
        ],
        "activationContext": "DATA_ACQUISITION",
        "azure": {
            "credentials": [
                {
                    "description": "$Env:ConnectionName",
                    "enabled": true,
                    "connectionId": "$($activationData['connectionId'])",
                    "servicePrincipalId": "$Env:clientId"
                }
            ],
            "locationFiltering": [
                "centralus",
                "centraluseuap",
                "eastus",
                "eastus2",
                "eastus2euap",
                "eastusstg",
                "northcentralus",
                "southcentralus",
                "southcentralusstg",
                "westcentralus",
                "westus",
                "westus2",
                "westus3",
                "canadacentral",
                "canadaeast",
                "mexicocentral",
                "francecentral",
                "francesouth",
                "germanynorth",
                "germanywestcentral",
                "italynorth",
                "northeurope",
                "norwayeast",
                "norwaywest",
                "polandcentral",
                "spaincentral",
                "swedencentral",
                "switzerlandnorth",
                "switzerlandwest",
                "uksouth",
                "ukwest",
                "westeurope",
                "israelcentral",
                "qatarcentral",
                "uaecentral",
                "uaenorth",
                "australiacentral",
                "australiacentral2",
                "australiaeast",
                "australiasoutheast",
                "centralindia",
                "eastasia",
                "japaneast",
                "japanwest",
                "jioindiacentral",
                "jioindiawest",
                "koreacentral",
                "koreasouth",
                "newzealandnorth",
                "southindia",
                "southeastasia",
                "westindia",
                "southafricanorth",
                "southafricawest",
                "brazilsouth",
                "brazilsoutheast",
                "brazilus"
            ],
            "subscriptionFiltering": [],
            "subscriptionFilteringMode": "INCLUDE",
            "tagFiltering": [],
            "tagEnrichment": [],
            "smartscapeConfiguration": {
                "enabled": true
            },
            "eventHubsConfiguration": [],
            "namespaces": []
        }
    }
}]
"@

Write-Output "Creating Dynatrace Azure Connection..."

try
{
    Write-Output "Req: $extensions_endpoint"
    $response = Invoke-WebRequest -SkipCertificateCheck `
        -ContentType "application/json" `
        -Method POST `
        -Uri "$extensions_endpoint" `
        -Headers @{
        "Accept" = "application/json"
        "Authorization" = "Bearer $Env:api_token"
    } `
        -Body ($configurationObject)
}
catch {
    throw "Extension Request failed with status code: $($_.ErrorDetails.Message)"
}
Write-Output "Done creating Dynatrace Azure Connection."