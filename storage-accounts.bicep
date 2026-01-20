param storageAccounts_storagefujivna1_name string = 'storagefujivna1'
param storageAccounts_storagefujivna2_name string = 'storagefujivna2'
param regionPrimary_name string = 'westus3'
param regionSecondary_name string = 'eastus2'

resource storageAccounts_storagefujivna1_name_resource 'Microsoft.Storage/storageAccounts@2025-01-01' = {
  name: storageAccounts_storagefujivna1_name
  location: regionPrimary_name
  sku: {
    name: 'Premium_LRS'
    tier: 'Premium'
  }
  kind: 'BlockBlobStorage'
  properties: {
    dnsEndpointType: 'Standard'
    defaultToOAuthAuthentication: false
    publicNetworkAccess: 'Enabled'
    allowCrossTenantReplication: false
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: true
    networkAcls: {
      bypass: 'AzureServices'
      virtualNetworkRules: []
      ipRules: []
      defaultAction: 'Allow'
    }
    supportsHttpsTrafficOnly: true
    encryption: {
      requireInfrastructureEncryption: false
      services: {
        file: {
          keyType: 'Account'
          enabled: true
        }
        blob: {
          keyType: 'Account'
          enabled: true
        }
      }
      keySource: 'Microsoft.Storage'
    }
  }
}

resource storageAccounts_storagefujivna2_name_resource 'Microsoft.Storage/storageAccounts@2025-01-01' = {
  name: storageAccounts_storagefujivna2_name
  location: regionSecondary_name
  sku: {
    name: 'Premium_LRS'
    tier: 'Premium'
  }
  kind: 'BlockBlobStorage'
  properties: {
    dnsEndpointType: 'Standard'
    defaultToOAuthAuthentication: false
    publicNetworkAccess: 'Enabled'
    allowCrossTenantReplication: false
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: true
    networkAcls: {
      bypass: 'AzureServices'
      virtualNetworkRules: []
      ipRules: []
      defaultAction: 'Allow'
    }
    supportsHttpsTrafficOnly: true
    encryption: {
      requireInfrastructureEncryption: false
      services: {
        file: {
          keyType: 'Account'
          enabled: true
        }
        blob: {
          keyType: 'Account'
          enabled: true
        }
      }
      keySource: 'Microsoft.Storage'
    }
  }
}

resource storageAccounts_storagefujivna1_name_default 'Microsoft.Storage/storageAccounts/blobServices@2025-01-01' = {
  parent: storageAccounts_storagefujivna1_name_resource
  name: 'default'
  sku: {
    name: 'Premium_LRS'
    tier: 'Premium'
  }
  properties: {
    changeFeed: {
      enabled: true
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 7
    }
    cors: {
      corsRules: []
    }
    deleteRetentionPolicy: {
      allowPermanentDelete: false
      enabled: true
      days: 7
    }
    isVersioningEnabled: true
  }
}

resource storageAccounts_storagefujivna2_name_default 'Microsoft.Storage/storageAccounts/blobServices@2025-01-01' = {
  parent: storageAccounts_storagefujivna2_name_resource
  name: 'default'
  sku: {
    name: 'Premium_LRS'
    tier: 'Premium'
  }
  properties: {
    changeFeed: {
      enabled: true
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 7
    }
    cors: {
      corsRules: []
    }
    deleteRetentionPolicy: {
      allowPermanentDelete: false
      enabled: true
      days: 7
    }
    isVersioningEnabled: true
  }
}

resource storageAccounts_storagefujivna2_name_default_containerdest 'Microsoft.Storage/storageAccounts/blobServices/containers@2025-01-01' = {
  parent: storageAccounts_storagefujivna2_name_default
  name: 'containerdest'
  properties: {
    immutableStorageWithVersioning: {
      enabled: false
    }
    defaultEncryptionScope: '$account-encryption-key'
    denyEncryptionScopeOverride: false
    publicAccess: 'None'
  }
  dependsOn: [
    storageAccounts_storagefujivna2_name_resource
  ]
}

resource storageAccounts_storagefujivna1_name_default_containersource 'Microsoft.Storage/storageAccounts/blobServices/containers@2025-01-01' = {
  parent: storageAccounts_storagefujivna1_name_default
  name: 'containersource'
  properties: {
    immutableStorageWithVersioning: {
      enabled: false
    }
    defaultEncryptionScope: '$account-encryption-key'
    denyEncryptionScopeOverride: false
    publicAccess: 'None'
  }
  dependsOn: [
    storageAccounts_storagefujivna1_name_resource
  ]
}

resource storageAccounts_storagefujivna1_name_e2f3b586_7347_4ede_b3f7_3d17bddb748f 'Microsoft.Storage/storageAccounts/objectReplicationPolicies@2025-01-01' = {
  parent: storageAccounts_storagefujivna1_name_resource
  name: 'e2f3b586-7347-4ede-b3f7-3d17bddb748f'
  properties: {
    metrics: {
      enabled: true
    }
    sourceAccount: storageAccounts_storagefujivna1_name_resource.id
    destinationAccount: storageAccounts_storagefujivna2_name_resource.id
    rules: [
      {
        ruleId: 'b32c3d90-8043-453f-9403-b0e43263c7dd'
        sourceContainer: 'containersource'
        destinationContainer: 'containerdest'
        filters: {
          minCreationTime: '1601-01-01T00:00:00Z'
        }
      }
    ]
  }
}

resource storageAccounts_storagefujivna2_name_e2f3b586_7347_4ede_b3f7_3d17bddb748f 'Microsoft.Storage/storageAccounts/objectReplicationPolicies@2025-01-01' = {
  parent: storageAccounts_storagefujivna2_name_resource
  name: 'e2f3b586-7347-4ede-b3f7-3d17bddb748f'
  properties: {
    sourceAccount: storageAccounts_storagefujivna1_name_resource.id
    destinationAccount: storageAccounts_storagefujivna2_name_resource.id
    rules: [
      {
        ruleId: 'b32c3d90-8043-453f-9403-b0e43263c7dd'
        sourceContainer: 'containersource'
        destinationContainer: 'containerdest'
        filters: {
          minCreationTime: '1601-01-01T00:00:00Z'
        }
      }
    ]
  }
}
