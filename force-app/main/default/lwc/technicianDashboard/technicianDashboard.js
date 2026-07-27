import { LightningElement, wire } from "lwc";
import { refreshApex } from "@salesforce/apex";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getTechnicians from "@salesforce/apex/TechnicianDashboardController.getTechnicians";
import getClaims from "@salesforce/apex/TechnicianDashboardController.getClaims";
import saveClaimUpdates from "@salesforce/apex/TechnicianDashboardController.saveClaimUpdates";

const COLUMNS = [
  { label: "Claim #", fieldName: "Name", type: "text" },
  { label: "Product", fieldName: "ProductName", type: "text" },
  { label: "Technician", fieldName: "TechnicianName", type: "text" },
  { label: "Region", fieldName: "Region__c", type: "text" },
  { label: "Status", fieldName: "Status__c", type: "text", editable: true },
  {
    label: "Claim Amount",
    fieldName: "Claim_Amount__c",
    type: "currency",
    editable: true
  },
  { label: "Date Opened", fieldName: "Date_Opened__c", type: "date-local" }
];

export default class TechnicianDashboard extends LightningElement {
  columns = COLUMNS;
  selectedTechnicianId = null;
  claims = [];
  draftValues = [];
  isSaving = false;

  technicianOptions = [{ label: "All Technicians", value: "" }];
  wiredClaimsResult;

  @wire(getTechnicians)
  wiredTechnicians({ data }) {
    if (data) {
      this.technicianOptions = [
        { label: "All Technicians", value: "" },
        ...data.map((tech) => ({ label: tech.Name, value: tech.Id }))
      ];
    }
  }

  @wire(getClaims, { technicianId: "$selectedTechnicianId" })
  wiredClaims(result) {
    this.wiredClaimsResult = result;
    if (result.data) {
      this.claims = result.data.map((claim) => this.flattenClaim(claim));
    } else if (result.error) {
      this.claims = [];
    }
  }

  flattenClaim(claim) {
    return {
      Id: claim.Id,
      Name: claim.Name,
      Status__c: claim.Status__c,
      Region__c: claim.Region__c,
      Claim_Amount__c: claim.Claim_Amount__c,
      Date_Opened__c: claim.Date_Opened__c,
      TechnicianName: claim.Technician__r ? claim.Technician__r.Name : "",
      ProductName:
        claim.Warranty__r && claim.Warranty__r.Product__r
          ? claim.Warranty__r.Product__r.Name
          : ""
    };
  }

  handleFilterChange(event) {
    this.selectedTechnicianId = event.detail.value || null;
  }

  async handleSave(event) {
    this.isSaving = true;
    try {
      await saveClaimUpdates({ updates: event.detail.draftValues });
      this.draftValues = [];
      await refreshApex(this.wiredClaimsResult);
      this.dispatchEvent(
        new ShowToastEvent({
          title: "Saved",
          message: "Claim updates saved.",
          variant: "success"
        })
      );
    } catch (error) {
      this.dispatchEvent(
        new ShowToastEvent({
          title: "Unable to save",
          message: error?.body?.message || "An unexpected error occurred.",
          variant: "error"
        })
      );
    } finally {
      this.isSaving = false;
    }
  }
}
