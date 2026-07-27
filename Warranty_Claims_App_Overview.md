**Warranty Claims Management App**

_A Salesforce Platform Portfolio Project_

Project Overview & Feature Handout

# **1\. What This Project Does**

This is an end-to-end Warranty Claims Management application built on the Salesforce Platform, modeled on a real business scenario: a company that sells physical products (appliances, equipment, machinery) needs to manage warranty claims from the moment a customer submits one through to resolution by a field technician.

Customers register products and submit warranty claims. The system automatically routes each claim to the right technician based on region and workload, escalates claims that sit open too long, routes high-value claims through a manager approval process, and keeps the customer informed at every stage. A conversational AI agent lets customers check claim status or submit a new claim in plain language, wired directly into the same records technicians work from.

_The purpose of the project is not the business problem itself — it's a vehicle to demonstrate the full range of Salesforce development skills in one coherent, explainable system, rather than several disconnected mini-projects._

# **2\. Core Data Model**

Custom objects and their relationships:

| Object          | Purpose                                                                                                                       |
| :-------------- | :---------------------------------------------------------------------------------------------------------------------------- |
| Product         | The item sold to a customer (e.g., a dishwasher, a piece of machinery).                                                       |
| Warranty        | Linked to a Product; tracks coverage start/end dates and terms.                                                               |
| Claim           | The central object — a warranty claim raised against a Product/Warranty, with record types for Standard vs. Expedited claims. |
| Claim Line Item | Individual parts or labor items associated with a Claim.                                                                      |
| Technician      | The field resource assigned to investigate and resolve a Claim.                                                               |

# **3\. Feature Breakdown by Skill Area**

_Each feature below was chosen deliberately to prove a specific Salesforce development competency, not just to add functionality._

## **Apex Development**

- **Trigger framework —** one handler class per object with a static recursion guard, instead of inline trigger logic.
- **Asynchronous Apex —** a nightly Batch Apex job flags expiring warranties, chained to a Queueable job for follow-up notifications; Schedulable Apex controls the run cadence.
- **Custom error handling —** structured exception classes and a custom Error Log object that captures and surfaces Apex exceptions for troubleshooting.
- **Apex REST endpoint —** a @RestResource exposing an endpoint so external systems can submit a claim directly into Salesforce.
- **Test coverage —** meaningful unit tests with real assertions, Test.startTest/stopTest, and HttpCalloutMock for mocking external callouts.

## **Frontend Development (LWC)**

- **Claim submission wizard —** a multi-step Lightning Web Component using parent-child communication and custom events.
- **Technician dashboard —** a lightning-datatable with inline editing, combining reactive @wire and imperative Apex calls.
- **Design system discipline —** built entirely on Lightning Design System components, no custom CSS workarounds.
- **Lightning Message Service —** cross-component communication between components that don't share a DOM tree.

## **Declarative Automation**

- **Screen Flows —** guided data capture for technicians in the field.
- **Approval Processes —** claims above a dollar threshold route through a manager approval chain.
- **Validation rules & formulas —** business logic handled declaratively where code isn't needed.

## **Integration**

- **Named Credentials \+ External Services —** a declarative callout to a parts-pricing API.
- **Platform Events —** a 'Claim Escalated' event published and consumed by subscriber Apex and LWC components, demonstrating event-driven architecture.

## **Security & Access Model**

- **Sharing model —** field-level security and sharing rules configured intentionally, including Apex-managed sharing for claims shared across territories.
- **Permission sets —** access granted through permission sets rather than profile bloat, reflecting modern access-model practice.

## **AI (Agentforce)**

- **Conversational agent —** a customer-facing agent grounded in Claim/Warranty data that can answer 'what's the status of my claim?' and take real action — creating or updating a claim — via an Action wired to an invocable Apex method.

## **DevOps & Engineering Practice**

- **Source control —** the entire project lives in GitHub using standard SFDX project structure (force-app layout).
- **CI pipeline —** a GitHub Actions workflow runs Apex tests and checks code coverage on every push.
- **Scratch org definition —** a project.json and package.xml so anyone can spin up the project from source, reflecting modern Salesforce DX practice rather than building only in the org UI.

# **4\. Why This Project Works as a Portfolio Piece**

It maps to a real, explainable business process, so every design decision — object model, automation, approval routing, AI agent — has a clear justification an interviewer can follow. It spans the full Salesforce stack in one project instead of scattering skills across disconnected samples: data modeling, declarative automation, programmatic development, integration, security, AI, and DevOps practice. And it reflects current market demand — Agentforce and AI-agent skills are among the most sought-after Salesforce competencies right now, and most portfolio projects don't include them.
