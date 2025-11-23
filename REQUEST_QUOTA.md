# How to Request Azure vCPU Quota Increase

## Quick Link

**Direct Link to Request:**
https://aka.ms/ProdportalCRP/#blade/Microsoft_Azure_Capacity/UsageAndQuota.ReactView/Parameters/%7B%22subscriptionId%22:%22657bf059-e3b7-401b-816d-367cac7b220a%22,%22command%22:%22openQuotaApprovalBlade%22,%22quotas%22:[%7B%22location%22:%22eastus%22,%22providerId%22:%22Microsoft.Compute%22,%22resourceName%22:%22cores%22,%22quotaRequest%22:%7B%22properties%22:%7B%22limit%22:40,%22unit%22:%22Count%22,%22name%22:%7B%22value%22:%22cores%22%7D%7D%7D%7D]%7D

## Step-by-Step via Azure Portal

1. **Open Azure Portal**: https://portal.azure.com
2. **Search for "Quotas"** in the top search bar
3. **Click "Quotas"** service
4. **Select "Compute"** provider
5. **Find "Total Regional vCPUs"** for **East US**
6. **Click the pencil icon** to edit
7. **Request new limit**: **40 vCPUs** (or more if needed)
8. **Business justification**: "Multi-region high availability development environment for testing Azure infrastructure"
9. **Submit request**

## Via Azure CLI

```bash
# Check current quota
az vm list-usage --location "East US" -o table

# Request increase (might not work for all subscription types)
az support tickets create \
  --ticket-name "Increase vCPU Quota East US" \
  --title "Request vCPU quota increase" \
  --description "Need 40 vCPUs in East US for multi-region HA development" \
  --severity "minimal" \
  --contact-first-name "Your" \
  --contact-last-name "Name" \
  --contact-method "email" \
  --contact-email "your-email@example.com"
```

## What to Request

### For Development (Minimal)
- **Current**: 10 vCPUs
- **Request**: **30 vCPUs**
- **Reason**: Basic multi-region testing

### For Full Development
- **Current**: 10 vCPUs  
- **Request**: **40-50 vCPUs**
- **Reason**: Full HA architecture with all tiers

## Timeline

- **Free tier subscriptions**: Usually approved within 1-2 business days
- **Pay-as-you-go**: Often instant or within hours
- **Enterprise**: Usually instant

## Alternative: Use Different Regions

If quota increase takes too long, split deployment across regions with separate quotas!

See next section for instructions.

