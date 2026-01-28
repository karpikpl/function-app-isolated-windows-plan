# .NET 8 Isolated Function App on Azure

This project deploys a .NET 8 isolated process Azure Function App running on a Windows App Service Plan with enterprise-grade security features.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Resource Group                           │
│                                                             │
│  ┌─────────────────┐    ┌─────────────────────────────┐     │
│  │  User Assigned  │    │      Function App           │     │
│  │ Managed Identity│◄───│  (Windows App Service Plan) │     │
│  └─────────────────┘    └──────────────┬──────────────┘     │
│          │                             │                    │
│          │                             │                    │
│          ▼                             ▼                    │
│  ┌─────────────────┐    ┌─────────────────────────────┐     │
│  │ Storage Account │    │   Application Insights      │     │
│  │   (Identity     │    │   + Log Analytics           │     │
│  │    Access)      │    │      Workspace              │     │
│  └─────────────────┘    └─────────────────────────────┘     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## Deployed Resources

| Resource | Description |
|----------|-------------|
| **Azure Function App** | .NET 8 isolated process function running on Windows App Service Plan (S1 Standard tier) |
| **App Service Plan** | Windows-based hosting plan for the Function App |
| **User Assigned Managed Identity** | Identity used for secure, keyless access to Azure resources |
| **Storage Account** | Used by Function App for runtime state, triggers, and bindings |
| **Application Insights** | Application performance monitoring and diagnostics |
| **Log Analytics Workspace** | Centralized logging and monitoring |

## Security Features

### Identity-Based Access (No Keys/Secrets)

This deployment uses **User Assigned Managed Identity** for all resource access, eliminating the need for connection strings or storage account keys:

- ✅ **No storage account keys** - Function App accesses storage via managed identity with RBAC roles:
  - Storage Blob Data Owner
  - Storage Queue Data Contributor
  - Storage Table Data Contributor
- ✅ **No connection strings stored** - All authentication uses Azure AD tokens
- ✅ **Principle of least privilege** - Only required permissions are assigned

### Network Security

The deployment includes several network security controls:

- **HTTPS Only** - All traffic is encrypted in transit
- **TLS 1.2 minimum** - Modern TLS version enforced
- **FTPS Disabled** - No FTP access to the app
- **SCM Site IP Restrictions** - Deployment endpoint can be restricted to your IP address

## Private Networking Configuration

Application could be configured with private networking.

## Prerequisites

- [Azure CLI](https://docs.microsoft.com/cli/azure/install-azure-cli)
- [Azure Developer CLI (azd)](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd)
- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0)

## Deployment

### Using Azure Developer CLI

```bash
# Login to Azure
azd auth login

# Initialize environment (first time only)
azd init

# Deploy infrastructure and application
azd up
```

### Configuration

The deployment automatically detects your public IP address and configures SCM site restrictions. You can override parameters in `infra/main.bicepparam` or via environment variables:

```bash
# Set custom IP for SCM access
azd env set MY_IP "your.ip.address"
```

## Project Structure

```
├── azure.yaml              # Azure Developer CLI configuration
├── infra/
│   ├── main.bicep          # Main infrastructure template
│   ├── main.bicepparam     # Parameter values
│   └── modules/
│       ├── compute/        # Function App, App Service Plan
│       ├── monitoring/     # Application Insights, Log Analytics
│       ├── storage/        # Storage Account
│       └── utils/          # Managed Identity
└── src/
    ├── HttpTrigger.cs      # HTTP trigger function
    ├── Program.cs          # Function app entry point
    └── host.json           # Function host configuration
```

## Local Development

```bash
# Navigate to source directory
cd src

# Restore dependencies
dotnet restore

# Run locally
func start
```

## License

This project is provided as-is for demonstration purposes.
