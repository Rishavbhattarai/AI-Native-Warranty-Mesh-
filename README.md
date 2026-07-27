# Warranty Claims Management

A Salesforce Platform portfolio project: an end-to-end warranty claims system for a company that sells physical products (appliances, equipment, machinery). Customers submit claims against a warranty, claims route to field technicians by region, high-value claims go through a manager approval process, and everything is grounded in a proper data model with declarative and programmatic automation working together.

The goal isn't the business problem — it's a single coherent system that demonstrates the full range of Salesforce development skills (data modeling, Apex, LWC, declarative automation, integration, and an AI agent) instead of several disconnected samples. See [`Warranty_Claims_App_Overview.md`](./Warranty_Claims_App_Overview.md) for the full feature rationale.

## What's in here

**Data model** — `Product__c` → `Warranty__c` → `Claim__c` (record types: Standard/Expedited) → `Claim_Line_Item__c`, plus `Technician__c` for field routing.

**Apex**

- Trigger framework (`TriggerHandler` base class with a recursion guard, `ClaimTriggerHandler` keeping technician workload in sync)
- Async jobs (`WarrantyExpirationBatch` → `WarrantyNotificationQueueable`, scheduled via `WarrantyExpirationSchedulable`)
- Structured error logging (`Error_Log__c` + `ErrorLogger`, reused as a general audit trail for Platform Events too)
- A `@RestResource` REST endpoint for external claim submission
- Two `@InvocableMethod` actions for an Agentforce agent
- A Named Credential–backed integration (`PartsPricingService`) with `HttpCalloutMock`-based tests

**Lightning Web Components**

- A 4-step claim submission wizard (parent/child architecture, custom events, no shared state mutation)
- A technician dashboard (`lightning-datatable` with inline editing, combining `@wire` and imperative Apex)
- An `escalationBanner` component subscribing to a Platform Event via `lightning/empApi`

**Declarative automation**

- A guided Screen Flow for technicians updating a claim in the field
- An Approval Process routing claims over $5,000 to a manager
- Validation rules for data integrity

**Integration & events**

- A Named Credential + Apex callout to a parts-pricing API
- A `Claim_Escalated__e` Platform Event, published by a trigger and consumed by both a subscriber trigger and a subscriber LWC

## Project structure

Standard Salesforce DX layout:

```
force-app/main/default/
  classes/          Apex classes + tests
  triggers/         ClaimTrigger, ClaimEscalatedTrigger
  objects/          Custom objects, fields, record types, validation rules
  lwc/               Lightning Web Components
  flows/             Screen Flow
  approvalProcesses/ Approval Process
  workflows/         Field updates used by the Approval Process
  permissionsets/    Warranty_App_Admin
  namedCredentials/  Parts_Pricing_API
  messageChannels/   Lightning Message Service channel
```

## Setup

Requires the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and Node.js.

```bash
npm install
sf org login web --alias agentorg --set-default
sf project deploy start --source-dir force-app --target-org agentorg
sf org assign permset --name Warranty_App_Admin --target-org agentorg
sf apex run --file scripts/apex/seed-data.apex --target-org agentorg
```

Then place `claimSubmissionWizard` and `technicianDashboard` on Lightning App Pages via App Builder (they aren't auto-assigned by deploy).

## Testing

```bash
npm run lint          # ESLint over LWC
npm test              # Jest unit tests for LWC

sf apex run test --target-org agentorg --test-level RunLocalTests --result-format human
```

## CI

`.github/workflows/ci.yml` runs on every push/PR: installs dependencies, lints and tests the LWC layer, then validates the Apex deploy and test suite against a connected org. See the workflow file for the exact test list — this org runs `RunSpecifiedTests` against just this project's own Apex classes rather than `RunLocalTests`, since the Developer Edition org this was built against ships with some pre-existing, unrelated demo Apex that doesn't compile cleanly.

## Notable engineering decisions

A few things worth calling out for anyone reading the code:

- **`ClaimSubmissionController.submitClaim` takes a JSON string, not a typed wrapper.** An earlier version took a typed `ClaimWizardInput` parameter; it worked in every Apex test (which constructed the wrapper directly in Apex) but silently arrived with blank fields over the real LWC→Apex wire path in the browser. Switched to manual `JSON.deserialize` and rewrote the tests to serialize/deserialize too, closing the gap between "tests pass" and "actually works."
- **`ClaimSubmissionController` and `TechnicianDashboardController` both wrap multi-object saves in a `Savepoint`/rollback.** A failed line item can't leave an orphaned Claim behind.
- **Field-level validation for Claim status leans on the platform's own restricted picklist enforcement** rather than duplicating the allowed-values list in Apex or JavaScript.
- **`ClaimTriggerHandler`'s recursion guard is keyed per handler _and_ trigger operation type**, not just per handler — a naive guard blocks legitimate sequential DML (insert then update in the same transaction) as well as true recursion.

## License

Portfolio project — no license specified.
