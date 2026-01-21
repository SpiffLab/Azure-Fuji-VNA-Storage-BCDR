// ============================================================================
// Object Replication Module for HDS DICOM Infrastructure
// This module enables cross-region object replication for storage accounts
// to support disaster recovery and data redundancy requirements.
// ============================================================================

// Input parameters
@description('Name prefix for naming resources consistently.')
@minLength(3)
@maxLength(15)
param resourcePrefix string

@description('Resource ID of the source storage account.')
param sourceStorageAccountId string

@description('Name of the source storage account.')
param sourceStorageAccountName string

@description('Location of the source storage account.')
param sourceLocation string

@description('Location for the destination (replica) storage account.')
@allowed([
  'eastus'
  'eastus2'
  'westus'
  'westus2'
  'westus3'
  'centralus'
  'northcentralus'
  'southcentralus'
  'northeurope'
  'westeurope'
  'uksouth'
  'ukwest'
  'australiaeast'
  'australiasoutheast'
  'southeastasia'
  'eastasia'
  'japaneast'
  'japanwest'
  'brazilsouth'
  'canadacentral'
  'canadaeast'
])
param destinationLocation string

@description('SKU for the destination storage account.')
@allowed([
  'Standard_LRS'
  'Standard_GRS'
  'Standard_RAGRS'
  'Standard_ZRS'
  'Premium_LRS'
])
param destinationSkuName string = 'Standard_LRS'

@description('Container names to replicate (array of container names).')
param containersToReplicate array

@description('Optional prefix filter for blobs to replicate.')
param blobPrefixFilter array = []

@description('Enable metrics for object replication.')
param enableMetrics bool = true

@description('Enable priority replication for faster sync.')
param enablePriorityReplication bool = false

@description('Tags to apply to all resources.')
param tags object = {}

// Variables
var destinationStorageAccountName = '${resourcePrefix}replica${uniqueString(resourceGroup().id)}'
var policyName = 'default'

// ============================================================================
// Destination Storage Account
// The destination account must be created first with versioning and change feed
// ============================================================================
resource destinationStorageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: take(destinationStorageAccountName, 24)
  location: destinationLocation
  tags: union(tags, {
    purpose: 'object-replication-destination'
    sourceAccount: sourceStorageAccountName
    sourceRegion: sourceLocation
  })
  kind: 'StorageV2'
  sku: {
    name: destinationSkuName
  }
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: true
    allowCrossTenantReplication: false
    networkAcls: {
      defaultAction: 'Allow'
      bypass: 'AzureServices'
    }
  }
}

// Enable blob versioning on destination account (required for object replication)
resource destinationBlobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: destinationStorageAccount
  name: 'default'
  properties: {
    isVersioningEnabled: true
    changeFeed: {
      enabled: true
      retentionInDays: 7
    }
    deleteRetentionPolicy: {
      enabled: true
      days: 7
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 7
    }
  }
}

// Create destination containers
resource destinationContainers 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = [for containerName in containersToReplicate: {
  parent: destinationBlobService
  name: containerName
  properties: {
    publicAccess: 'None'
  }
}]

// ============================================================================
// Source Storage Account - Enable versioning and change feed
// These settings are required for object replication to function
// ============================================================================
resource existingSourceStorageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' existing = {
  name: sourceStorageAccountName
}

resource sourceBlobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: existingSourceStorageAccount
  name: 'default'
  properties: {
    isVersioningEnabled: true
    changeFeed: {
      enabled: true
      retentionInDays: 7
    }
    deleteRetentionPolicy: {
      enabled: true
      days: 7
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 7
    }
  }
}

// ============================================================================
// Object Replication Policy - Destination Account
// The policy must be created on the destination account first
// ============================================================================
resource destinationReplicationPolicy 'Microsoft.Storage/storageAccounts/objectReplicationPolicies@2023-05-01' = {
  parent: destinationStorageAccount
  name: policyName
  dependsOn: [
    destinationBlobService
    destinationContainers
    sourceBlobService
  ]
  properties: {
    sourceAccount: sourceStorageAccountId
    destinationAccount: destinationStorageAccount.id
    rules: [for (containerName, index) in containersToReplicate: {
      sourceContainer: containerName
      destinationContainer: containerName
      filters: empty(blobPrefixFilter) ? null : {
        prefixMatch: blobPrefixFilter
      }
    }]
    metrics: {
      enabled: enableMetrics
    }
    priorityReplication: {
      enabled: enablePriorityReplication
    }
  }
}

// ============================================================================
// Object Replication Policy - Source Account
// Created after destination policy with matching policy and rule IDs
// ============================================================================
resource sourceReplicationPolicy 'Microsoft.Storage/storageAccounts/objectReplicationPolicies@2023-05-01' = {
  parent: existingSourceStorageAccount
  name: destinationReplicationPolicy.properties.policyId
  dependsOn: [
    destinationReplicationPolicy
  ]
  properties: {
    sourceAccount: sourceStorageAccountId
    destinationAccount: destinationStorageAccount.id
    rules: [for (containerName, index) in containersToReplicate: {
      sourceContainer: containerName
      destinationContainer: containerName
      ruleId: destinationReplicationPolicy.properties.rules[index].ruleId
      filters: empty(blobPrefixFilter) ? null : {
        prefixMatch: blobPrefixFilter
      }
    }]
    metrics: {
      enabled: enableMetrics
    }
    priorityReplication: {
      enabled: enablePriorityReplication
    }
  }
}

// ============================================================================
// Outputs
// ============================================================================
@description('Resource ID of the destination storage account.')
output destinationStorageAccountId string = destinationStorageAccount.id

@description('Name of the destination storage account.')
output destinationStorageAccountName string = destinationStorageAccount.name

@description('Primary blob endpoint of the destination storage account.')
output destinationBlobEndpoint string = destinationStorageAccount.properties.primaryEndpoints.blob

@description('Object replication policy ID.')
output replicationPolicyId string = destinationReplicationPolicy.properties.policyId

@description('Location of the destination storage account.')
output destinationLocation string = destinationStorageAccount.location

@description('Containers configured for replication.')
output replicatedContainers array = containersToReplicate
