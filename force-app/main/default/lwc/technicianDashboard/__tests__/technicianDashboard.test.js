import { createElement } from "lwc";
import TechnicianDashboard from "c/technicianDashboard";
import getTechnicians from "@salesforce/apex/TechnicianDashboardController.getTechnicians";
import getClaims from "@salesforce/apex/TechnicianDashboardController.getClaims";
import saveClaimUpdates from "@salesforce/apex/TechnicianDashboardController.saveClaimUpdates";
import { refreshApex } from "@salesforce/apex";

jest.mock(
  "@salesforce/apex/TechnicianDashboardController.getTechnicians",
  () => {
    const { createApexTestWireAdapter } = require("@salesforce/sfdx-lwc-jest");
    return { default: createApexTestWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/TechnicianDashboardController.getClaims",
  () => {
    const { createApexTestWireAdapter } = require("@salesforce/sfdx-lwc-jest");
    return { default: createApexTestWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/TechnicianDashboardController.saveClaimUpdates",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex",
  () => ({ refreshApex: jest.fn(() => Promise.resolve()) }),
  { virtual: true }
);

const TECHNICIANS = [
  { Id: "001xx000003GYQIAA4", Name: "Alex Rivera" },
  { Id: "001xx000003GYQJAA4", Name: "Jordan Blake" }
];

const CLAIMS = [
  {
    Id: "a06xx000003GYQIAA4",
    Name: "CLM-0001",
    Status__c: "New",
    Region__c: "Northeast",
    Claim_Amount__c: 250,
    Date_Opened__c: "2026-07-01",
    Technician__r: { Name: "Alex Rivera" },
    Warranty__r: { Product__r: { Name: "Compact Dishwasher" } }
  }
];

describe("c-technician-dashboard", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("renders claims from the wired data into the datatable", async () => {
    const element = createElement("c-technician-dashboard", {
      is: TechnicianDashboard
    });
    document.body.appendChild(element);

    getTechnicians.emit(TECHNICIANS);
    getClaims.emit(CLAIMS);
    await Promise.resolve();

    const datatable = element.shadowRoot.querySelector("lightning-datatable");
    expect(datatable.data).toHaveLength(1);
    expect(datatable.data[0].TechnicianName).toBe("Alex Rivera");
    expect(datatable.data[0].ProductName).toBe("Compact Dishwasher");
  });

  it('builds technician filter options including "All Technicians"', async () => {
    const element = createElement("c-technician-dashboard", {
      is: TechnicianDashboard
    });
    document.body.appendChild(element);

    getTechnicians.emit(TECHNICIANS);
    await Promise.resolve();

    const combobox = element.shadowRoot.querySelector("lightning-combobox");
    expect(combobox.options).toHaveLength(3);
    expect(combobox.options[0].label).toBe("All Technicians");
  });

  it("saves draft values via Apex and refreshes the wired data", async () => {
    saveClaimUpdates.mockResolvedValue();
    const element = createElement("c-technician-dashboard", {
      is: TechnicianDashboard
    });
    document.body.appendChild(element);

    getTechnicians.emit(TECHNICIANS);
    getClaims.emit(CLAIMS);
    await Promise.resolve();

    const datatable = element.shadowRoot.querySelector("lightning-datatable");
    const draftValues = [
      { Id: "a06xx000003GYQIAA4", Status__c: "In Progress" }
    ];
    datatable.dispatchEvent(
      new CustomEvent("save", { detail: { draftValues } })
    );
    await Promise.resolve();
    await Promise.resolve();

    expect(saveClaimUpdates).toHaveBeenCalledWith({ updates: draftValues });
    expect(refreshApex).toHaveBeenCalled();
  });
});
