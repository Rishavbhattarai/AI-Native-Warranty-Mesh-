import { LightningElement, api } from "lwc";

const REGION_OPTIONS = [
  { label: "Northeast", value: "Northeast" },
  { label: "Southeast", value: "Southeast" },
  { label: "Midwest", value: "Midwest" },
  { label: "West", value: "West" }
];

const RECORD_TYPE_OPTIONS = [
  { label: "Standard", value: "Standard" },
  { label: "Expedited", value: "Expedited" }
];

export default class ClaimDetailsForm extends LightningElement {
  @api
  get initialValues() {
    return this._initialValues;
  }
  set initialValues(value) {
    this._initialValues = value || {};
    this.warrantyLabel = this._initialValues.warrantyLabel || "";
    this.region = this._initialValues.region || "";
    this.description = this._initialValues.description || "";
    this.claimAmount = this._initialValues.claimAmount;
    this.recordTypeName = this._initialValues.recordTypeName || "Standard";
  }

  _initialValues = {};
  warrantyLabel = "";
  region = "";
  description = "";
  claimAmount;
  recordTypeName = "Standard";

  regionOptions = REGION_OPTIONS;
  recordTypeOptions = RECORD_TYPE_OPTIONS;

  handleRegionChange(event) {
    this.region = event.detail.value;
  }

  handleDescriptionChange(event) {
    this.description = event.detail.value;
  }

  handleClaimAmountChange(event) {
    this.claimAmount = event.detail.value;
  }

  handleRecordTypeChange(event) {
    this.recordTypeName = event.detail.value;
  }

  handleBack() {
    this.dispatchEvent(new CustomEvent("back"));
  }

  handleContinue() {
    const inputs = this.template.querySelectorAll(
      "lightning-input, lightning-combobox, lightning-radio-group"
    );
    let allValid = true;
    inputs.forEach((input) => {
      if (!input.reportValidity()) {
        allValid = false;
      }
    });
    if (!allValid) {
      return;
    }

    this.dispatchEvent(
      new CustomEvent("next", {
        detail: {
          region: this.region,
          description: this.description,
          claimAmount: this.claimAmount ? Number(this.claimAmount) : null,
          recordTypeName: this.recordTypeName
        }
      })
    );
  }
}
