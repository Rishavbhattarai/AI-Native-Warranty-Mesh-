import { LightningElement, api } from "lwc";

export default class ClaimReview extends LightningElement {
  @api wizardData;
  @api isSubmitting = false;

  get lineItems() {
    return (this.wizardData?.lineItems || []).map((item, index) => ({
      ...item,
      key: `line-${index}`,
      lineTotal: (Number(item.quantity) * Number(item.unitCost)).toFixed(2)
    }));
  }

  get hasLineItems() {
    return this.lineItems.length > 0;
  }

  get claimAmountDisplay() {
    return this.wizardData?.claimAmount != null
      ? this.wizardData.claimAmount
      : "—";
  }

  handleBack() {
    this.dispatchEvent(new CustomEvent("back"));
  }

  handleSubmit() {
    this.dispatchEvent(new CustomEvent("submitclaim"));
  }
}
