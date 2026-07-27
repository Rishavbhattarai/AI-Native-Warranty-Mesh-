import { LightningElement } from "lwc";
import { subscribe, unsubscribe, onError } from "lightning/empApi";
import { ShowToastEvent } from "lightning/platformShowToastEvent";

const CHANNEL = "/event/Claim_Escalated__e";

export default class EscalationBanner extends LightningElement {
  subscription;
  recentEscalations = [];

  connectedCallback() {
    subscribe(CHANNEL, -1, (message) => this.handleEvent(message)).then(
      (response) => {
        this.subscription = response;
      }
    );
    onError((error) => {
      console.error("EMP API error", JSON.stringify(error));
    });
  }

  disconnectedCallback() {
    if (this.subscription) {
      unsubscribe(this.subscription, () => {
        this.subscription = undefined;
      });
    }
  }

  handleEvent(message) {
    const payload = message.data.payload;
    this.recentEscalations = [
      {
        key: message.data.event.replayId,
        claimNumber: payload.Claim_Number__c,
        region: payload.Region__c
      },
      ...this.recentEscalations
    ].slice(0, 5);

    this.dispatchEvent(
      new ShowToastEvent({
        title: "Claim Escalated",
        message: `Claim ${payload.Claim_Number__c} was escalated in ${payload.Region__c}.`,
        variant: "warning",
        mode: "sticky"
      })
    );
  }

  get hasEscalations() {
    return this.recentEscalations.length > 0;
  }
}
