import { LightningElement, wire } from "lwc";
import getWarrantyOptions from "@salesforce/apex/ClaimSubmissionController.getWarrantyOptions";

export default class WarrantySelect extends LightningElement {
  options = [];
  selectedWarrantyId;
  error;
  isLoading = true;

  @wire(getWarrantyOptions)
  wiredWarranties({ data, error }) {
    this.isLoading = false;
    if (data) {
      this.options = data.map((warranty) => ({
        label: warranty.label,
        value: warranty.warrantyId
      }));
      this.error = undefined;
    } else if (error) {
      this.error = error.body ? error.body.message : error.message;
      this.options = [];
    }
  }

  get hasNoWarranties() {
    return !this.isLoading && !this.error && this.options.length === 0;
  }

  get isContinueDisabled() {
    return !this.selectedWarrantyId;
  }

  handleChange(event) {
    this.selectedWarrantyId = event.detail.value;
  }

  handleContinue() {
    const selected = this.options.find(
      (option) => option.value === this.selectedWarrantyId
    );
    this.dispatchEvent(
      new CustomEvent("warrantyselected", {
        detail: {
          warrantyId: this.selectedWarrantyId,
          warrantyLabel: selected ? selected.label : ""
        }
      })
    );
  }
}
