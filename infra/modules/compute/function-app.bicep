@description('Azure region for resources')
param location string = resourceGroup().location

@description('Function App name')
param funcAppName string

@description('App Service Plan name')
param appServicePlanName string

@description('Application Insights connection string')
param appInsightsConnectionString string

param storageAccountName string

param managedIdentityId string

param myIpAddress string = ''

param tags object = {}

@description('App Service Plan SKU name (e.g., S1, P1v2, P1v3)')
param appServicePlanSkuName string = 'B1'

@description('App Service Plan SKU tier (e.g., Standard, PremiumV2, PremiumV3)')
param appServicePlanSkuTier string = 'Standard'

// split managed identity resource ID to get the name
var identityParts = split(managedIdentityId, '/')
// get the name of the managed identity
var managedIdentityName = length(identityParts) > 0 ? identityParts[length(identityParts) - 1] : ''

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-07-31-preview' existing = {
  name: managedIdentityName
}

// App Service Plan - Windows
resource appServicePlan 'Microsoft.Web/serverfarms@2024-04-01' = {
  name: appServicePlanName
  location: location
  sku: {
    name: appServicePlanSkuName
    tier: appServicePlanSkuTier
  }
  kind: 'app'
  properties: {
    reserved: false // false for Windows
  }
}

// Function App - Windows .NET Isolated
resource functionApp 'Microsoft.Web/sites@2024-04-01' = {
  name: funcAppName
  location: location
  kind: 'functionapp'
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentityId}': {}
    }
  }
  tags: tags
  properties: {
    serverFarmId: appServicePlan.id
    httpsOnly: true
    siteConfig: {
      netFrameworkVersion: 'v8.0'
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      use32BitWorkerProcess: false
      scmIpSecurityRestrictions: empty(myIpAddress) ? [] : [
        {
          ipAddress: '${myIpAddress}/32'
          action: 'Allow'
          priority: 100
          description: 'Allow my IP'
        }
      ]
      vnetRouteAllEnabled: true
      scmIpSecurityRestrictionsDefaultAction: 'Deny'
      appSettings: [
        {
          name: 'FUNCTIONS_EXTENSION_VERSION'
          value: '~4'
        }
        {
          name: 'FUNCTIONS_WORKER_RUNTIME'
          value: 'dotnet-isolated'
        }
        {
          name: 'AzureWebJobsStorage__accountName'
          value: storageAccountName
        }
        {
          name: 'AzureWebJobsStorage__credential'
          value: 'managedidentity'
        }
        {
          name: 'AZURE_CLIENT_ID'
          value: identity.properties.clientId
        }
        {
          name: 'AzureWebJobsStorage__clientId'
          value: identity.properties.clientId
        }
        {
          name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
          value: appInsightsConnectionString
        }
      ]
    }
  }
}

output functionAppId string = functionApp.id
output functionAppName string = functionApp.name
output functionAppPrincipalId string = functionApp.identity.?principalId ?? identity.properties.principalId
output functionAppDefaultHostName string = functionApp.properties.defaultHostName
output appServicePlanId string = appServicePlan.id
