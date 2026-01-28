metadata name = 'Dotnet 8 Isolated Function App'
metadata description = 'Dotnet 8 Isolated Function App on App Service Plan with User Assigned Managed Identity and Monitoring'

@description('Azure region for resources')
param location string = resourceGroup().location

@description('Your public IP address for secure access to Function App SCM site')
param myIpAddress string = ''

param tags object = {
  'azd-environment': 'function-app-isolated'
  'hidden-title': 'Dotnet 8 Isolated Function App on app service plan'
  SecurityControl: 'Ignore'
}

var uniqueSuffix = uniqueString(resourceGroup().id)

module funapp_identity 'modules/utils/user-assigned-managed-identity.bicep' = {
  name: 'functionapp-identity-deployment'
  params: {
    tags: tags
    location: location
    name: 'function-isolated-uami-${uniqueSuffix}'
  }
}

// Deploy monitoring resources (Log Analytics, App Insights)
module monitoring 'modules/monitoring/monitoring.bicep' = {
  name: 'monitoring-deployment'
  params: {
    tags: tags
    location: location
    logAnalyticsWorkspaceName: 'law-${uniqueSuffix}'
    applicationInsightsName: 'appi-${uniqueSuffix}'
  }
}

// Deploy storage account
module storage 'modules/storage/storage-account.bicep' = {
  name: 'storage-deployment'
  params: {
    tags: tags
    location: location
    name: 'st${uniqueSuffix}'
    publicAccessEnabled: true
    userAssignedManagedIdentityPrincipalId: funapp_identity.outputs.AZURE_RESOURCE_USER_ASSIGNED_IDENTITY_PRINCIPAL_ID
    logAnalyticsWorkspaceId: monitoring.outputs.AZURE_RESOURCE_MONITORING_LOG_ANALYTICS_ID
  }
}

// Deploy Function App and App Service Plan
module functionApp 'modules/compute/function-app.bicep' = {
  name: 'function-app-deployment'
  params: {
    location: location
    storageAccountName: storage.outputs.AZURE_STORAGE_ACCOUNT_NAME
    myIpAddress: myIpAddress
    funcAppName: 'funcapp-isolated-${uniqueSuffix}'
    managedIdentityId: funapp_identity.outputs.AZURE_RESOURCE_USER_ASSIGNED_IDENTITY_ID
    appServicePlanName: 'appserviceplan-${uniqueSuffix}'
    appInsightsConnectionString: monitoring.outputs.AZURE_RESOURCE_MONITORING_APP_INSIGHTS_CONNECTION_STRING
    tags: union(tags, {
      'azd-service-name': 'function-app'
    })
  }
}

// Outputs
output functionAppName string = functionApp.outputs.functionAppName
output functionAppHostName string = functionApp.outputs.functionAppDefaultHostName
