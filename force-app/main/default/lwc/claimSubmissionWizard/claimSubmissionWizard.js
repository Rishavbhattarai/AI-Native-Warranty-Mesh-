import { LightningElement, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { publish, MessageContext } from "lightning/messageService";
import submitClaim from "@salesforce/apex/ClaimSubmissionController.submitClaim";
import CLAIM_UPDATE_CHANNEL from "@salesforce/messageChannel/ClaimUpdateChannel";

const INITIAL_WIZARD_DATA = {
  warrantyId: null,
  warrantyLabel: "",
  region: "",
  description: "",
  claimAmount: null,
  recordTypeName: "Standard",
  lineItems: []
};

export default class ClaimSubmissionWizard extends LightningElement {
  currentStep = 1;
  wizardData = { ...INITIAL_WIZARD_DATA };
  isSubmitting = false;
  submittedClaimNumber;

  @wire(MessageContext)
  messageContext;

  get isStep1() {
    return this.currentStep === 1;
  }
  get isStep2() {
    return this.currentStep === 2;
  }
  get isStep3() {
    return this.currentStep === 3;
  }
  get isStep4() {
    return this.currentStep === 4;
  }
  get isSuccess() {
    return this.currentStep === 5;
  }

  handleWarrantySelected(event) {
    this.wizardData = {
      ...this.wizardData,
      warrantyId: event.detail.warrantyId,
      warrantyLabel: event.detail.warrantyLabel
    };
    this.currentStep = 2;
  }

  handleDetailsNext(event) {
    this.wizardData = { ...this.wizardData, ...event.detail };
    this.currentStep = 3;
  }

  handleLineItemsNext(event) {
    this.wizardData = { ...this.wizardData, lineItems: event.detail.lineItems };
    this.currentStep = 4;
  }

  handleBackToStep1() {
    this.currentStep = 1;
  }
  handleBackToStep2() {
    this.currentStep = 2;
  }
  handleBackToStep3() {
    this.currentStep = 3;
  }

  async handleSubmitClaim() {
    this.isSubmitting = true;
    try {
      const inputJson = JSON.stringify({
        warrantyId: this.wizardData.warrantyId,
        region: this.wizardData.region,
        description: this.wizardData.description,
        claimAmount: this.wizardData.claimAmount,
        recordTypeName: this.wizardData.recordTypeName,
        lineItems: this.wizardData.lineItems
      });
      const result = await submitClaim({ inputJson });
      this.submittedClaimNumber = result.claimNumber;
      this.currentStep = 5;
      publish(this.messageContext, CLAIM_UPDATE_CHANNEL, {
        claimId: result.claimId,
        eventType: "created"
      });
    } catch (error) {
      this.dispatchEvent(
        new ShowToastEvent({
          title: "Unable to submit claim",
          message: error?.body?.message || "An unexpected error occurred.",
          variant: "error"
        })
      );
    } finally {
      this.isSubmitting = false;
    }
  }

  handleStartOver() {
    this.wizardData = { ...INITIAL_WIZARD_DATA };
    this.submittedClaimNumber = undefined;
    this.currentStep = 1;
  }
}
