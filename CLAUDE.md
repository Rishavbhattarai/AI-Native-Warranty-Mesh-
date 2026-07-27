# Warranty Claims Management App — Progress Handoff

Portfolio project on the Salesforce Platform. Full context/feature list lives in `Warranty_Claims_App_Overview.md` — read that first for the "why."

## Org & Project Info

- SFDX project root: this directory (`force-app/main/default/...`)
- Connected org alias: `agentorg` (Developer Edition, username `test_agentai@tests.com`)
- Git: initialized locally, **no commits made yet** (nothing pushed to GitHub — no remote configured)
- Permissions: `.claude/settings.local.json` has broad allow-rules for `sf`/`sfdx`/`git`/file ops in this project (personal, gitignored)

## Completed So Far (~9 hours in)

**1. SFDX project scaffold**

- Standard `force-app/main/default` layout generated via `sf project generate`
- `sfdx-project.json`, scratch org def, ESLint/Jest/Prettier config in place
- Empty standard folders exist for `classes`, `triggers`, `lwc`, `flexipages`, etc. — nothing built in them yet

**2. Data model — deployed and live in `agentorg`**

| Object               | Key Fields                                                                                                                    | Notes                                 |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------- | ------------------------------------- |
| `Product__c`         | Model_Number__c, Category__c (picklist), Description__c                                                                       |                                       |
| `Warranty__c`        | Product__c (lookup, required), Coverage_Start/End_Date__c, Terms__c, Status__c                                                |                                       |
| `Claim__c`           | Warranty__c (lookup, required), Technician__c (lookup), Status__c, Region__c, Claim_Amount__c, Description__c, Date_Opened__c | **Record Types: Standard, Expedited** |
| `Claim_Line_Item__c` | Claim__c (master-detail), Type__c (Part/Labor), Description__c, Quantity__c, Unit_Cost__c, Line_Total__c (formula)            |                                       |
| `Technician__c`      | Region__c, Email__c, Phone__c, Active_Case_Load__c, User__c (lookup to User)                                                  |                                       |

**3. Access model**

- `Warranty_App_Admin` permission set — full CRUD on all 5 objects, field-level security on optional fields, record type visibility for Claim
- Assigned to `test_agentai@tests.com`

**4. Apex trigger framework — deployed and live in `agentorg`**

- `TriggerHandler.cls` — virtual base class, static recursion guard keyed per handler + Trigger.operationType (allows sequential DML in one transaction, blocks true re-entrant recursion)
- `ClaimTriggerHandler.cls` — extends it; keeps `Technician.Active_Case_Load__c` in sync with each technician's open Claims (assign/close/reassign/delete/undelete)
- `ClaimTrigger.trigger` — single-line delegate, listens on full lifecycle (before/after insert/update/delete/undelete)
- `ClaimTriggerHandlerTest.cls` + `TriggerHandlerTest.cls` — 7 passing tests, real assertions, coverage requirement met

**5. Async Apex + error logging — deployed and live in `agentorg`**

- `Error_Log__c` object + `ErrorLogger.cls` — structured exception logging, never breaks caller transaction
- `WarrantyExpirationBatch.cls` — flags warranties Expired/Expiring Soon (30-day window), chains to queueable
- `WarrantyNotificationQueueable.cls` — stamps `Warranty__c.Last_Notified_Date__c`
- `WarrantyExpirationSchedulable.cls` — controls run cadence, not yet actually scheduled in the org (no `System.schedule` call made outside tests — do that when ready to go live with a cadence)
- 12 passing tests total across the whole Apex layer so far

**6. Apex REST endpoint — deployed and live in `agentorg`**

- `ClaimSubmissionResource.cls` — `@RestResource(urlMapping='/v1/claims/*')`, `POST` creates a Claim from external payload (warrantyId, technicianId, region, status, description, claimAmount, dateOpened, recordTypeName)
- Validates Id type + existence for warrantyId, Id type for technicianId, record type name via `Schema.getRecordTypeInfosByDeveloperName()`
- Returns 201/400/500 with structured JSON response; unexpected errors go through `ErrorLogger`
- 19 passing tests total across the whole Apex layer

## Not Started Yet

- Apex test coverage
- LWC components (claim wizard, technician dashboard, LMS)
- Flows (screen flow, approval process)
- Validation rules
- Integration (Named Credentials, External Services, Platform Events)
- Sharing rules / Apex-managed sharing
- Agentforce conversational agent
- GitHub remote + CI pipeline (repo not pushed anywhere yet)

**7. Demo data seed script — run against `agentorg`**

- `scripts/apex/seed-data.apex` — destructive (purges + reseeds), dev-org-only
- Seeds 3 Products, 3 Warranties (Active / Expiring Soon / Expired), 4 Technicians, 5 Claims (mixed statuses, both record types, mixed regions), 4 Claim Line Items
- Re-run anytime with: `sf apex run --file scripts/apex/seed-data.apex --target-org agentorg`
- Verified the trigger's case-load sync against real data (Technician.Active_Case_Load__c correctly reflects open assigned claims)

**8. Claim submission wizard (LWC) — deployed and live in `agentorg`**

- `claimSubmissionWizard` (parent orchestrator, 4-step: warranty → details → line items → review) + 4 child components (`warrantySelect`, `claimDetailsForm`, `claimLineItems`, `claimReview`), all communicating via custom events (no direct parent-state mutation from children)
- Apex: refactored claim-creation logic out of `ClaimSubmissionResource` into a shared `ClaimService` class (used by both the REST endpoint and the new `ClaimSubmissionController` LWC controller — avoids duplicated validation)
- `ClaimSubmissionController` wraps Claim + Claim Line Item inserts in a `Savepoint`/rollback so a bad line item can't leave an orphaned Claim
- 24 Apex tests + 14 Jest tests, all passing; ESLint clean
- **Placed on an App Page and verified working end-to-end in the browser.** App Page "Claim Submission" (API name `Claim_Submission`) exists in `agentorg`, reachable via App Launcher. Built by hand in Lightning App Builder since a hand-authored FlexiPage kept failing on undocumented/inconsistent region-name validation for `flexipage:defaultAppHomeTemplate` — gave up guessing and used the UI directly.
- **Real bug found and fixed during browser testing**: `ClaimSubmissionController.submitClaim` originally took a typed `ClaimWizardInput` wrapper parameter. Client-side data was always correct (verified via temporary console logging), but the value silently arrived as blank on the Apex side via the real LWC→Aura wire path — every Apex test passed because they constructed the wrapper directly in Apex, never exercising the actual JSON deserialization Aura performs for imperative calls, so the bug never surfaced in CI-style testing. Fixed by changing the method to accept a JSON string (`submitClaim(String inputJson)`) and deserializing manually with `JSON.deserialize(...)`, then rewrote the Apex tests to call `JSON.serialize(input)` too, closing the coverage gap. **Lesson: Apex tests for `@AuraEnabled` methods that build the wrapper object directly in Apex do not prove the LWC wire path works — worth remembering for any future `@AuraEnabled` method with an object parameter.**
- Browser testing also surfaced and worked around a Chrome extension permission quirk (per-domain approval needed on each new subdomain hop) and confirmed Lightning platform JS bundles can need a hard reload (Cmd+Shift+R) to pick up a fresh LWC deploy when testing manually.

**9. Technician dashboard (LWC) — deployed and live in `agentorg`**

- `technicianDashboard` — `lightning-datatable` listing Claims (Claim #, Product, Technician, Region, Status, Claim Amount, Date Opened), with `Status__c` and `Claim_Amount__c` inline-editable
- Technician filter combobox backed by a reactive `@wire(getTechnicians)`; claims list is `@wire(getClaims, { technicianId: '$selectedTechnicianId' })`, reactive on the filter
- `TechnicianDashboardController.saveClaimUpdates` called imperatively on datatable save, then `refreshApex` on the wired claims result — combines `@wire` + imperative Apex per the spec
- Relies on the platform's own restricted-picklist enforcement to reject invalid `Status__c` values on save (no duplicated validation logic in Apex/JS)
- 5 Apex tests (`TechnicianDashboardControllerTest`) + 3 Jest tests, all passing
- **Placed on an App Page ("Technician Dashboard", API name `Technician_Dashboard`) and fully verified in the browser**: technician filter narrows the list correctly (tested against a single technician), inline-edited a Claim's Status to "Resolved," saved via `saveClaimUpdates`, confirmed the toast, confirmed the row updated, and confirmed via direct query that `ClaimTriggerHandler` correctly decremented the technician's `Active_Case_Load__c` to 0 as a result — full stack, real data, working.
- Note for future page-building: the App Builder drag-and-drop occasionally drops a component twice if the canvas re-renders mid-drag; always verify the canvas (and the live page) shows exactly one instance before calling a page done — this happened here and was caught and fixed by selecting the extra instance and pressing Delete.

**10. Lightning Message Service — partially wired, one side blocked**

- `ClaimUpdateChannel` message channel created and deployed
- `claimSubmissionWizard` **publishes** to it on successful claim submission (`{ claimId, eventType: 'created' }`) — deployed, tested, working
- `technicianDashboard` was meant to **subscribe** and auto-refresh, but every deploy attempt (isolated, bundled, with waits, with a forced channel redeploy) fails identically with `org.auraframework.throwable.AuraRuntimeException: Unable to retrieve metadata for descriptor: markup://c:__LightningMessageChannel__ClaimUpdateChannel` — reproducible only for this _second_ consumer of the channel, never for the wizard. Root cause not identified (not an Apex-existence race, not a naming issue, not resolved by waiting or redeploying the channel). Deferred rather than keep guessing.
- **To resume**: try subscribing from `technicianDashboard` again in a fresh session (platform-side quirks like this sometimes clear on their own), or fall back to a `refreshApex` on component `connectedCallback` polling / a custom Platform Event if LMS keeps failing for this component specifically.

**11. Declarative automation — deployed and verified in `agentorg`**

- **Validation rules**: `Warranty__c.Coverage_End_After_Start` (end date must be after start date), `Claim__c.Claim_Amount_Not_Negative` (amount can't be negative)
- **Approval Process**: `Claim__c.High_Value_Claim_Approval` — entry criteria `Claim_Amount__c > 5000`, single step assigned to the admin user (no manager hierarchy exists in this dev org, so the running user stands in as approver — noted as a demo simplification), backed by 3 Workflow Field Updates in `force-app/main/default/workflows/Claim__c.workflow-meta.xml` (`Set_Status_Pending_Approval`, `Set_Status_Approved`, `Set_Status_Rejected`). **Verified end-to-end via `scripts/apex/test-approval-process.apex`**: submit → Status flips to "Pending Approval" → approve → Status flips to "Approved", confirmed by direct query. Test record cleaned up after.
- **Screen Flow**: `Technician_Claim_Update` — guided data capture for a technician in the field: enter a claim number → Get Records → 3-way decision (not found / closed / editable) → update Status (picklist choice set: In Progress/Resolved/Escalated), append Visit Notes to Description via a formula resource, optionally correct the Claim Amount → Update Records → confirmation screen. **Verified live in browser**: both the "editable" path (CLM-0001 → Resolved, description correctly appended, trigger correctly dropped the technician's case load to 0) and the "not found" path were exercised successfully.
- One authoring lesson worth remembering: **Flow metadata XML requires all elements of the same tag grouped together in strict alphabetical order** (all `<screens>` together, all `<recordLookups>` together, etc.) — interleaving them in logical/execution order (which is how a human would naturally write it) throws `Element X is duplicated at this location`. Deploy validation catches this immediately and clearly, unlike the FlexiPage region-name issue earlier.
- Browser automation note: mid-session the Chrome extension's screenshot capture started timing out (tab appeared "frozen") while the underlying page was actually fine — worked around by driving the interaction via `read_page` (accessibility tree) and a shadow-DOM-piercing `javascript_tool` query/click instead of relying on screenshots. Worth trying this fallback again if screenshots start failing in a future session.

**12. Agentforce — Apex actions done and tested; agent creation itself blocked**

- `GetClaimStatusAction.cls` — `@InvocableMethod`, looks up a Claim by claim number, returns status/region/technician/product/amount/description
- `CreateWarrantyClaimAction.cls` — `@InvocableMethod`, creates a Claim against a Warranty (accepts either the Warranty's record Id or its warranty number), reuses `ClaimService` under the hood
- Both deployed, permission-set access granted, 6 Apex tests passing (`GetClaimStatusActionTest`, `CreateWarrantyClaimActionTest`)
- **Blocked**: creating the actual Agent in Agentforce Builder. First attempt failed with "We couldn't assign the agent user" — this dev org's Agentforce agent-user license pool was exhausted by 4 pre-existing demo agents (Coral Cloud Agent, Coral Cloud Experience Agent, Einstein Copilot, Local Info Agent, all part of the org's pre-loaded "Coral Cloud Resorts" sample app, unrelated to this project). User deactivated one to free a license, but subsequent creation attempts (4 total, including a hard reload) silently reset back to the start screen with no error, toast, or console message — never reproduced the working "Name your agent" dialog again. Root cause not identified. Also worth noting: browser screenshot capture was broken for this entire session (CDP timeout, tab not actually frozen), so all of this was driven blind via the accessibility tree and shadow-DOM-piercing JS queries, which may have masked something a human looking at the actual screen would catch immediately.
- **To resume**: try again in a fresh session (screenshot capture may work again, making this much faster to diagnose), or just create the agent by hand in Setup → Agentforce Studio → Agents → New Agent (name "Warranty Claims Agent", description grounded in Claim/Warranty data), then add the two Apex actions above as agent Actions and write a topic/instructions telling it when to use each.

**13. Integration — deployed and verified live in `agentorg`**

- **Named Credential + Apex callout**: `Parts_Pricing_API` (Legacy-type Named Credential, no-auth, endpoint `https://dummyjson.com`) + `PartsPricingService.getPartPricing(partId)` — calls `callout:Parts_Pricing_API/products/{id}`, parses title/price. First attempt used `fakestoreapi.com`, which returned a live 403 (bot protection) despite mocked tests passing — swapped to `dummyjson.com`, confirmed working both via `HttpCalloutMock`-based unit tests (2 passing, covering success and non-200 status) and a **live callout** (`scripts/apex/test-parts-pricing-callout.apex`, confirmed real data returned). Not yet wired into any UI (e.g., a "look up pricing" button in the claim line items screen) — the integration layer itself is the deliverable here; UI wiring would be a natural follow-up.
- **Platform Events**: `Claim_Escalated__e` (fields: `Claim_Id__c`, `Claim_Number__c`, `Region__c`, `Escalated_Date__c`). Published by `ClaimTriggerHandler.afterUpdate` whenever a Claim's `Status__c` transitions _into_ `Escalated` (not on every save while already escalated). Consumed by `ClaimEscalatedTrigger` (after insert on the event), which logs to `Error_Log__c` with `Log_Level__c = 'Info'` — reusing the existing error-log infrastructure as a general audit trail rather than inventing a new object. Also consumed by `escalationBanner` LWC via `lightning/empApi` `subscribe`, showing a live toast + running list of recent escalations. **Verified live end-to-end**: escalated a real claim via script, confirmed the `Error_Log__c` entry appeared with the correct message and related record Id a few seconds later (event delivery is async even with `PublishAfterCommit`), then reset the test claim and deleted the test log entry. Apex-side pub/sub also covered by 2 new tests in `ClaimTriggerHandlerTest` using `Test.getEventBus().deliver()`. `escalationBanner` has 4 Jest tests (subscribe on connect, renders + toasts on event, unsubscribe on disconnect, empty state) — all passing. **Not yet placed on a page** — same manual Lightning App Builder step as the wizard/dashboard; skipped this session due to persistent browser/screenshot instability (see Agentforce note above), safe to add later via the now-proven App Builder workflow.
- Metadata authoring notes for next time: Named Credential's new two-object model (`SecuredEndpoint` type) requires at least one `namedCredentialParameters` entry even with no auth — the old single-object `Legacy` type (with `<principalType>` + `<protocol>NoAuthentication</protocol>`) is much simpler for a no-auth demo callout and deploys cleanly. Platform Events are just a `CustomObject` with `<eventType>`/`<publishBehavior>` plus normal custom fields — no special risk, deployed clean on the first attempt.

## Immediate Next Step

1. Agentforce agent creation (see note above) — needs a fresh attempt, ideally with working screenshots.
2. Place `escalationBanner` on a page (e.g. alongside the Technician Dashboard) and revisit the technicianDashboard → LMS subscribe issue — both optional polish, not blocking, both need a stable browser session.
3. Then: CI pipeline + polish + README/demo.

## Time Estimate (hours, part-time pace)

| Phase                                                                                 | Hours      | Status                         |
| ------------------------------------------------------------------------------------- | ---------- | ------------------------------ |
| SFDX setup + data model + security model                                              | 8–10       | ✅ Done                        |
| Apex — trigger framework                                                              | 3–4        | ✅ Done                        |
| Apex — async jobs + error logging                                                     | 4–5        | ✅ Done                        |
| Apex — REST endpoint + tests                                                          | 5–6        | ✅ Done                        |
| Demo data seed script                                                                 | 1          | ✅ Done                        |
| LWC — claim submission wizard (incl. App Page setup + browser debugging)              | 9–10       | ✅ Done                        |
| LWC — dashboard + LMS (LMS subscribe side deferred, see note above)                   | 8–10       | ✅ Done                        |
| Declarative automation (Flows, Approval Process, validation)                          | 8          | ✅ Done                        |
| Integration (Named Credentials + parts-pricing callout, Platform Events)              | 10–12      | ✅ Done                        |
| Agentforce agent + action (Apex actions done; agent creation blocked, see note above) | 8          | Partial                        |
| CI pipeline + polish + README/demo                                                    | 8          | Not started                    |
| **Total**                                                                             | **~77–89** | **~58 done, ~19–31 remaining** |
